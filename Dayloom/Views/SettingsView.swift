import SwiftData
import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationScheduler
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var testSent = false
    @State private var showContacts = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ScreenHeader(title: "Settings")

                    if notifications.status == .denied {
                        permissionBanner
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel("Notification defaults")
                        VStack(spacing: 0) {
                            DatePicker(selection: Binding(get: { settings.defaultTime }, set: { settings.defaultTime = $0 }),
                                       displayedComponents: .hourAndMinute) {
                                Label("Default reminder time", systemImage: "clock")
                            }
                            .padding(16)
                            ForEach(OccasionType.allCases) { t in
                                Divider()
                                NavigationLink {
                                    DefaultRemindersView(type: t)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: t.symbol).foregroundStyle(t.accent)
                                            .frame(width: 36, height: 36)
                                            .background(t.container, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(t.title).font(.body.weight(.semibold))
                                            Text(settings.defaultOffsets(for: t).reversed().map(\.label).joined(separator: ", "))
                                                .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant).lineLimit(2)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.onSurfaceVariant)
                                    }
                                    .padding(16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .foregroundStyle(Theme.onSurface)
                        .card()

                        Button {
                            Task {
                                await notifications.scheduleTest()
                                testSent = notifications.isAuthorized
                            }
                        } label: {
                            Label("Send test notification", systemImage: "bell.badge")
                                .font(.body.weight(.semibold))
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .foregroundStyle(Theme.primary)
                                .card()
                        }
                        if testSent {
                            Text("Test alert scheduled for 5 seconds from now. Lock your phone or go to the Home Screen to see it.")
                                .font(.footnote).foregroundStyle(Theme.onSurfaceVariant)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel("Preferences")
                        VStack(spacing: 0) {
                            Toggle(isOn: $settings.showAge) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Show age on birthdays")
                                    Text("Display turning age when birth year is set")
                                        .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
                                }
                            }
                            .padding(16)
                            Divider()
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Appearance")
                                Picker("Appearance", selection: $settings.appearance) {
                                    ForEach(AppearanceMode.allCases) { Text($0.title).tag($0) }
                                }
                                .pickerStyle(.segmented)
                            }
                            .padding(16)
                        }
                        .foregroundStyle(Theme.onSurface)
                        .card()
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel("Import")
                        Button { showContacts = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "person.crop.circle.badge.plus")
                                    .font(.title3).foregroundStyle(Theme.primary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Import from Contacts").font(.body.weight(.semibold))
                                    Text("Add birthdays and anniversaries saved on your contacts")
                                        .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.onSurfaceVariant)
                            }
                            .padding(16)
                            .foregroundStyle(Theme.onSurface)
                            .card()
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel("Backup & restore")
                        BackupCard()
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel("About")
                        HStack {
                            Text("Version")
                            Spacer()
                            Text(version).foregroundStyle(Theme.onSurfaceVariant).monospacedDigit()
                        }
                        .foregroundStyle(Theme.onSurface)
                        .padding(16)
                        .card()
                    }
                }
                .padding(.horizontal, Theme.pageMargin)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .background(Theme.backdrop)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showContacts) { ContactsImportView() }
            .task { await notifications.refreshStatus() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await notifications.refreshStatus() } }
            }
            .onChange(of: settings.showAge) { _, _ in
                Task { await notifications.sync(context: context, showAge: settings.showAge) }
            }
        }
    }

    private var permissionBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.slash.fill")
                .font(.title3).foregroundStyle(Theme.error)
                .frame(width: 44, height: 44)
                .background(Theme.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Notifications are off").font(.system(size: 17, weight: .semibold))
                Text("Enable alerts so you never miss a birthday or anniversary.").font(.subheadline)
            }
            .foregroundStyle(Theme.onSurface)
            Spacer(minLength: 4)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 12).padding(.vertical, 8)
            .foregroundStyle(Theme.onPrimary).background(Theme.primary, in: Capsule())
        }
        .padding(16)
        .card(tint: Theme.error.opacity(0.12))
    }
}

/// Edit the default reminders for one occasion type.
struct DefaultRemindersView: View {
    let type: OccasionType
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("New \(type.title.lowercased()) occasions start with these reminders. Existing ones are not changed.")
                    .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
                ReminderChips(selected: Binding(
                    get: { settings.defaultOffsets(for: type) },
                    set: { settings.setDefaultOffsets($0, for: type) }
                ))
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
            }
            .padding(Theme.pageMargin)
        }
        .background(Theme.backdrop)
        .navigationTitle(type.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
