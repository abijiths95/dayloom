import SwiftData
import SwiftUI

@main
struct DayloomApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var notifications = NotificationScheduler()
    @StateObject private var backup = BackupManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(notifications)
                .environmentObject(backup)
                .preferredColorScheme(settings.appearance.colorScheme)
        }
        .modelContainer(for: Occasion.self)
    }
}

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationScheduler
    @EnvironmentObject private var backup: BackupManager
    @Query private var occasions: [Occasion]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = DebugFlags.tab

    var body: some View {
        Group {
            if settings.hasOnboarded {
                TabView(selection: $tab) {
                    UpcomingView()
                        .tabItem { Label("Upcoming", systemImage: "clock.badge") }
                        .tag(0)
                    AllOccasionsView()
                        .tabItem { Label("All", systemImage: "calendar") }
                        .tag(1)
                    SettingsView()
                        .tabItem { Label("Settings", systemImage: "gearshape") }
                        .tag(2)
                }
                .tint(Theme.primary)
            } else {
                OnboardingView()
            }
        }
        .task {
            #if DEBUG
            if DemoSeed.isRequested { DemoSeed.run(context: context, settings: settings) }
            #endif
            await resync()
        }
        .onChange(of: scenePhase) { _, phase in
            // Rolling the schedule forward each time the app is opened keeps the 64-notification window fresh.
            if phase == .active { Task { await resync() } }
            // Daily backup: when the app opens, and again as it leaves the screen.
            if phase != .inactive { backup.backUpIfDue(context: context) }
        }
        // Also back up every time an occasion is added.
        .onChange(of: occasions.count) { old, new in
            if new > old { backup.backUpNow(context: context) }
        }
        .onChange(of: settings.hasOnboarded) { _, _ in Task { await resync() } }
    }

    private func resync() async {
        await notifications.refreshStatus()
        guard settings.hasOnboarded else { return }
        await notifications.sync(context: context, showAge: settings.showAge)
    }
}
