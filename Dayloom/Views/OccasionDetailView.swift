import SwiftData
import SwiftUI

struct OccasionDetailView: View {
    let occasion: Occasion

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var notifications: NotificationScheduler
    @EnvironmentObject private var settings: AppSettings
    @State private var showEdit = false
    @State private var confirmDelete = false

    private var today: Date { Calendar.current.startOfDay(for: .now) }
    private var info: OccasionInfo { occasion.info }
    private var type: OccasionType { occasion.type }

    private var occurrence: Date {
        let d = info.date
        return d.nextOccurrence(onOrAfter: today)
            ?? d.date(inYear: d.year ?? Calendar.current.component(.year, from: today))
    }

    private var isPast: Bool { occurrence < today }

    private struct Scheduled: Identifiable {
        let offset: ReminderOffset
        let fire: Date
        var id: String { offset.id }
    }

    private var scheduled: [Scheduled] {
        let cal = Calendar.current
        return occasion.offsets.tidied.compactMap { o in
            cal.date(bySettingHour: occasion.reminderHour, minute: occasion.reminderMinute, second: 0, of: o.fireDay(for: occurrence))
                .map { Scheduled(offset: o, fire: $0) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                hero
                remindersCard
                if !occasion.notes.isEmpty { notesCard }
                actions
            }
            .padding(.horizontal, Theme.pageMargin)
            .padding(.vertical, 16)
        }
        .background(Theme.backdrop)
        .navigationTitle(type.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: shareText) { Image(systemName: "square.and.arrow.up") }
            }
        }
        .sheet(isPresented: $showEdit) { OccasionFormView(occasion: occasion, settings: settings) }
        .confirmationDialog("Delete \(occasion.title)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: delete)
        } message: {
            Text("This removes the occasion and cancels its \(occasion.offsets.count) scheduled reminders.")
        }
    }

    private var shareText: String {
        "\(occasion.title) · \(occurrence.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))"
    }

    // MARK: Pieces

    private var hero: some View {
        VStack(spacing: 12) {
            Image(systemName: type.symbol)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(type.accent)
                .frame(width: 80, height: 80)
                .background(type.container, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            Text(type == .other && !occasion.customLabel.isEmpty ? occasion.customLabel : type.title)
                .font(.caption.weight(.semibold)).textCase(.uppercase).tracking(0.8)
                .foregroundStyle(type.onContainer)
                .padding(.horizontal, 12).padding(.vertical, 4)
                .background(type.container, in: Capsule())
            Text(occasion.title)
                .font(.system(size: 30, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.onSurface)
            VStack(spacing: 4) {
                Text(isPast ? "Past" : Countdown.headline(from: today, to: occurrence))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(type.accent)
                    .monospacedDigit()
                Text(occurrence.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                    .font(.subheadline)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            if let m = info.milestone(on: occurrence, showAge: settings.showAge) {
                Label(m.replacingOccurrences(of: "Turns", with: "Turning"), systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .foregroundStyle(type.onContainer)
                    .background(type.container, in: Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .card()
    }

    private var remindersCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionLabel("Scheduled reminders")
                Spacer()
                Text("\(scheduled.count) alerts").font(.caption.weight(.semibold)).foregroundStyle(Theme.onSurfaceVariant)
            }
            if scheduled.isEmpty {
                Text("No reminders set.").font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
            }
            let nextID = scheduled.first { $0.fire > .now }?.id
            ForEach(scheduled) { s in
                let isNext = s.id == nextID
                let passed = s.fire <= .now
                HStack(spacing: 12) {
                    Image(systemName: isNext ? "bell.badge.fill" : "bell")
                        .foregroundStyle(isNext ? Theme.primary : Theme.onSurfaceVariant)
                        .frame(width: 36, height: 36)
                        .background(Theme.containerLow, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.offset.label).font(.body.weight(.semibold))
                        Text(s.fire.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()))
                            .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant).monospacedDigit()
                    }
                    Spacer()
                    if isNext {
                        Text("Next").font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .foregroundStyle(Theme.onPrimary).background(Theme.primary, in: Capsule())
                    } else if passed {
                        Text("Sent").font(.caption).foregroundStyle(Theme.onSurfaceVariant)
                    }
                }
                .foregroundStyle(Theme.onSurface)
                .opacity(passed ? 0.6 : 1)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Notes")
            Text(occasion.notes)
                .font(.body)
                .foregroundStyle(Theme.onSurface)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .card()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actions: some View {
        HStack(spacing: 12) {
            Button { showEdit = true } label: {
                Label("Edit", systemImage: "pencil")
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .foregroundStyle(Theme.onPrimary)
                    .background(Theme.primary, in: Capsule())
            }
            Button(role: .destructive) { confirmDelete = true } label: {
                Label("Delete", systemImage: "trash")
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .foregroundStyle(Theme.error)
                    .card()
                    .clipShape(Capsule())
            }
        }
        .font(.body.weight(.semibold))
    }

    private func delete() {
        context.delete(occasion)
        try? context.save()
        dismiss()
        Task { await notifications.sync(context: context, showAge: settings.showAge) }
    }
}
