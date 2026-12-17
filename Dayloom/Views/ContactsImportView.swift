import Contacts
import SwiftData
import SwiftUI
import UIKit

/// Pick birthdays, anniversaries and other dates from Contacts and add them as occasions.
struct ContactsImportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationScheduler
    @Query private var existing: [Occasion]

    private enum Phase: Equatable { case loading, denied, failed, ready }

    @State private var phase: Phase = .loading
    @State private var candidates: [ContactCandidate] = []
    @State private var selected: Set<String> = []

    private var knownIDs: Set<String> { Set(existing.map(\.uid)) }
    private var knownKeys: Set<String> {
        Set(existing.map { ContactCandidate.key(type: $0.type, day: $0.day, month: $0.month, title: $0.title) })
    }

    private func isAdded(_ c: ContactCandidate) -> Bool {
        knownIDs.contains(c.id) || knownKeys.contains(c.duplicateKey)
    }

    private var importable: [ContactCandidate] { candidates.filter { !isAdded($0) } }

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .loading:
                    ProgressView("Reading contacts…").frame(maxWidth: .infinity, maxHeight: .infinity)
                case .denied:
                    message(
                        "Contacts access is off",
                        "Allow access in Settings to import birthdays and anniversaries. Dayloom only reads names and dates, and nothing leaves your phone.",
                        action: ("Open Settings", openSettings)
                    )
                case .failed:
                    message("Couldn't read contacts", "Please try again.", action: ("Try again", { Task { await load() } }))
                case .ready:
                    if candidates.isEmpty {
                        message("No dates found", "None of your contacts have a birthday or anniversary saved.", action: nil)
                    } else {
                        list
                    }
                }
            }
            .background(Theme.backdrop)
            .navigationTitle("Import from Contacts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .task { await load() }
        }
    }

    // MARK: Pieces

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("\(importable.count) new · \(candidates.count - importable.count) already added")
                        .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
                    Spacer()
                    Button(selected.count == importable.count ? "Select none" : "Select all") {
                        selected = selected.count == importable.count ? [] : Set(importable.map(\.id))
                    }
                    .font(.subheadline.weight(.semibold))
                    .disabled(importable.isEmpty)
                }
                VStack(spacing: 0) {
                    ForEach(Array(candidates.enumerated()), id: \.element.id) { index, c in
                        if index > 0 { Divider() }
                        row(c)
                    }
                }
                .card()
                Text("New occasions use your default reminders and reminder time from Settings.")
                    .font(.footnote).foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(Theme.pageMargin)
            .padding(.bottom, 80)
        }
        .overlay(alignment: .bottom) { importButton }
    }

    private func row(_ c: ContactCandidate) -> some View {
        let added = isAdded(c)
        let on = selected.contains(c.id)
        return Button {
            if on { selected.remove(c.id) } else { selected.insert(c.id) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: c.type.symbol).foregroundStyle(c.type.accent)
                    .frame(width: 36, height: 36)
                    .background(c.type.container, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title).font(.body.weight(.semibold)).lineLimit(2)
                    Text(subtitle(c)).font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
                }
                Spacer()
                if added {
                    Text("Added").font(.caption.weight(.semibold)).foregroundStyle(Theme.onSurfaceVariant)
                } else {
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(on ? Theme.primary : Theme.outline)
                }
            }
            .padding(14)
            .contentShape(Rectangle())
            .opacity(added ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.onSurface)
        .disabled(added)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var importButton: some View {
        Button(action: importSelected) {
            Text(selected.isEmpty ? "Select dates to import" : "Import \(selected.count)")
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .foregroundStyle(Theme.onPrimary)
                .background(selected.isEmpty ? Theme.outline : Theme.primary, in: Capsule())
        }
        .disabled(selected.isEmpty)
        .padding(.horizontal, Theme.pageMargin)
        .padding(.bottom, 12)
    }

    private func message(_ title: String, _ text: String, action: (String, () -> Void)?) -> some View {
        EmptyStateCard(title: title, message: text, actionTitle: action?.0, actionSymbol: nil, action: action?.1)
            .padding(Theme.pageMargin)
            .frame(maxHeight: .infinity, alignment: .top)
    }

    private func subtitle(_ c: ContactCandidate) -> String {
        var comps = DateComponents(year: c.year ?? 2000, month: c.month, day: c.day)
        comps.calendar = .current
        let date = comps.date ?? .now
        let day = date.formatted(.dateTime.day().month(.wide))
        if let year = c.year { return "\(day), \(year)" }
        return day
    }

    // MARK: Actions

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }

    private func load() async {
        phase = .loading
        if CNContactStore.authorizationStatus(for: .contacts) == .notDetermined {
            _ = try? await CNContactStore().requestAccess(for: .contacts)
        }
        switch CNContactStore.authorizationStatus(for: .contacts) {
        case .denied, .restricted:
            phase = .denied
            return
        default:
            break
        }
        do {
            let found = try await Task.detached(priority: .userInitiated) { try ContactCandidate.loadAll() }.value
            candidates = found
            selected = Set(found.filter { !isAdded($0) }.map(\.id))
            phase = .ready
        } catch {
            phase = .failed
        }
    }

    private func importSelected() {
        for c in candidates where selected.contains(c.id) && !isAdded(c) {
            context.insert(Occasion(
                uid: c.id,
                title: c.title,
                type: c.type,
                customLabel: c.customLabel,
                day: c.day,
                month: c.month,
                year: c.year,
                repeatsYearly: true,
                reminderHour: settings.defaultHour,
                reminderMinute: settings.defaultMinute,
                offsets: settings.defaultOffsets(for: c.type)
            ))
        }
        try? context.save()
        Task {
            if notifications.status == .notDetermined { await notifications.requestAuthorization() }
            await notifications.sync(context: context, showAge: settings.showAge)
        }
        dismiss()
    }
}
