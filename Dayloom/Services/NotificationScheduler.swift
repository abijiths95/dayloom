import Foundation
import UserNotifications

/// Owns everything that talks to `UNUserNotificationCenter`.
@MainActor
final class NotificationScheduler: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published private(set) var status: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()
    private static let idPrefix = "dayloom."
    private static let testID = "dayloom.test"

    override init() {
        super.init()
        center.delegate = self
    }

    var isAuthorized: Bool {
        status == .authorized || status == .provisional || status == .ephemeral
    }

    func refreshStatus() async {
        status = await center.notificationSettings().authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        await refreshStatus()
        return granted
    }

    /// Replaces every pending Dayloom notification with a fresh plan.
    func reschedule(_ occasions: [OccasionInfo], showAge: Bool) async {
        await refreshStatus()
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(Self.idPrefix) && $0 != Self.testID }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        guard isAuthorized else { return }

        let calendar = Calendar.current
        for r in ReminderPlanner.plan(occasions, showAge: showAge, calendar: calendar) {
            let content = UNMutableNotificationContent()
            content.title = r.title
            content.body = r.body
            content.sound = .default
            content.userInfo = ["occasionUID": r.occasionUID]
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: r.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: r.id, content: content, trigger: trigger))
        }
    }

    func scheduleTest() async {
        if status == .notDetermined { await requestAuthorization() }
        guard isAuthorized else { return }
        let content = UNMutableNotificationContent()
        content.title = "🎂 Mom's Birthday"
        content.body = "Tomorrow · Turns 58"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: Self.testID, content: content, trigger: trigger))
    }

    // Show banners even while the app is in the foreground.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}
