import SwiftData
import SwiftUI

/// Add / edit sheet. Pass `nil` to create a new occasion.
struct OccasionFormView: View {
    let occasion: Occasion?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var notifications: NotificationScheduler
    @EnvironmentObject private var settings: AppSettings

    @State private var type: OccasionType
    @State private var title: String
    @State private var customLabel: String
    @State private var date: Date
    @State private var includeYear: Bool
    @State private var repeatsYearly: Bool
    @State private var time: Date
    @State private var notes: String
    @State private var offsets: [ReminderOffset]
    @State private var offsetsEdited: Bool
    @State private var confirmDelete = false

    init(occasion: Occasion?, settings: AppSettings) {
        self.occasion = occasion
        let cal = Calendar.current
        if let o = occasion {
            let year = o.year ?? cal.component(.year, from: .now)
            _type = State(initialValue: o.type)
            _title = State(initialValue: o.title)
            _customLabel = State(initialValue: o.customLabel)
            _date = State(initialValue: o.info.date.date(inYear: year))
            _includeYear = State(initialValue: o.year != nil)
            _repeatsYearly = State(initialValue: o.repeatsYearly)
            _time = State(initialValue: cal.date(bySettingHour: o.reminderHour, minute: o.reminderMinute, second: 0, of: .now) ?? .now)
            _notes = State(initialValue: o.notes)
            _offsets = State(initialValue: o.offsets)
            _offsetsEdited = State(initialValue: true)
        } else {
            _type = State(initialValue: .birthday)
            _title = State(initialValue: "")
            _customLabel = State(initialValue: "")
            _date = State(initialValue: .now)
            _includeYear = State(initialValue: true)
            _repeatsYearly = State(initialValue: true)
            _time = State(initialValue: settings.defaultTime)
            _notes = State(initialValue: "")
            _offsets = State(initialValue: settings.defaultOffsets(for: .birthday))
            _offsetsEdited = State(initialValue: false)
        }
    }

    private var canSave: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    private var draft: OccasionInfo {
        let c = Calendar.current
        let d = c.dateComponents([.year, .month, .day], from: date)
        let t = c.dateComponents([.hour, .minute], from: time)
        return OccasionInfo(
            uid: occasion?.uid ?? "draft",
            title: title,
            type: type,
            customLabel: customLabel,
            date: OccasionDate(day: d.day ?? 1, month: d.month ?? 1, year: includeYear ? d.year : nil, repeatsYearly: repeatsYearly),
            hour: t.hour ?? 9,
            minute: t.minute ?? 0,
            offsets: offsets
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    typePicker
                    details
                    remindersSection
                    if occasion != nil {
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Text("Delete occasion")
                                .font(.body.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundStyle(Theme.error)
                                .card()
                        }
                    }
                }
                .padding(.horizontal, Theme.pageMargin)
                .padding(.vertical, 20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.backdrop)
            .navigationTitle(occasion == nil ? "New occasion" : "Edit occasion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).fontWeight(.semibold).disabled(!canSave)
                }
            }
            .confirmationDialog("Delete \(title.isEmpty ? "this occasion" : title)?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive, action: delete)
            } message: {
                Text("This removes the occasion and cancels its scheduled reminders.")
            }
        }
    }

    // MARK: Sections

    private var typePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Type")
            HStack(spacing: 8) {
                ForEach(OccasionType.allCases) { t in
                    let on = t == type
                    Button {
                        type = t
                        if !offsetsEdited { offsets = settings.defaultOffsets(for: t) }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: t.symbol).font(.title2).foregroundStyle(t.accent)
                            Text(t.title).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(on ? t.onContainer : Theme.onSurfaceVariant)
                        .background(on ? t.container : Theme.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(on ? t.accent : Theme.outline.opacity(0.4), lineWidth: on ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            if type == .other {
                TextField("Custom label (e.g. Travel, Renewal)", text: $customLabel)
                    .padding(14)
                    .card()
            }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Details")
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Name or title").font(.caption.weight(.semibold)).foregroundStyle(Theme.onSurfaceVariant)
                    TextField("e.g. Mom, Wedding anniversary", text: $title)
                        .font(.system(size: 17, weight: .semibold))
                        .textInputAutocapitalization(.words)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                Divider()
                DatePicker("Date", selection: $date, displayedComponents: .date).padding(16)
                Divider()
                Toggle(isOn: $includeYear) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Include year")
                        Text("Turn off if the birth or start year is unknown")
                            .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
                    }
                }
                .padding(16)
                Divider()
                HStack {
                    Text("Repeat")
                    Spacer()
                    Picker("Repeat", selection: $repeatsYearly) {
                        Text("Every year").tag(true)
                        Text("Once").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 190)
                }
                .padding(16)
                Divider()
                DatePicker("Reminder time", selection: $time, displayedComponents: .hourAndMinute).padding(16)
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes").font(.caption.weight(.semibold)).foregroundStyle(Theme.onSurfaceVariant)
                    TextField("Gift ideas, venue, or reservation notes…", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            .foregroundStyle(Theme.onSurface)
            .card()
        }
    }

    private var remindersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionLabel("Reminders")
                Spacer()
                Text("Defaults from Settings").font(.caption).foregroundStyle(Theme.onSurfaceVariant)
            }
            VStack(alignment: .leading, spacing: 12) {
                ReminderChips(selected: Binding(
                    get: { offsets },
                    set: { offsets = $0; offsetsEdited = true }
                ))
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .card()
        }
    }

    private var summary: String {
        guard !offsets.isEmpty else { return "No reminders. You won't be notified for this occasion." }
        let next = draft.date.nextOccurrence(onOrAfter: .now)
        guard let next else { return "This one-off occasion is in the past, so no reminders will fire." }
        let cal = Calendar.current
        let d = draft
        let fires = offsets.tidied.compactMap { o -> Date? in
            cal.date(bySettingHour: d.hour, minute: d.minute, second: 0, of: o.fireDay(for: next))
        }
        .filter { $0 > .now }
        guard !fires.isEmpty else { return "All reminder times for the next occasion have already passed." }
        let list = fires.map { $0.formatted(.dateTime.day().month(.abbreviated)) }.joined(separator: ", ")
        return "You'll be reminded on \(list) at \(fires[0].formatted(date: .omitted, time: .shortened))."
    }

    // MARK: Actions

    private func save() {
        let d = draft
        let target: Occasion
        if let occasion {
            target = occasion
        } else {
            target = Occasion(title: d.title, type: d.type, day: d.date.day, month: d.date.month, year: d.date.year,
                              repeatsYearly: d.date.repeatsYearly, reminderHour: d.hour, reminderMinute: d.minute, offsets: d.offsets)
            context.insert(target)
        }
        target.title = title.trimmingCharacters(in: .whitespaces)
        target.type = type
        target.customLabel = type == .other ? customLabel.trimmingCharacters(in: .whitespaces) : ""
        target.day = d.date.day
        target.month = d.date.month
        target.year = d.date.year
        target.repeatsYearly = repeatsYearly
        target.reminderHour = d.hour
        target.reminderMinute = d.minute
        target.notes = notes
        target.offsets = offsets.tidied
        try? context.save()
        resync()
        dismiss()
    }

    private func delete() {
        if let occasion { context.delete(occasion) }
        try? context.save()
        resync()
        dismiss()
    }

    private func resync() {
        Task {
            if notifications.status == .notDetermined { await notifications.requestAuthorization() }
            await notifications.sync(context: context, showAge: settings.showAge)
        }
    }
}
