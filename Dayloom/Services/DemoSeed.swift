import Foundation
import SwiftData

/// Debug-only launch flags used to capture screenshots (e.g. `-tab 1 -showForm YES`). Always false in release.
enum DebugFlags {
    static var tab: Int { value { UserDefaults.standard.integer(forKey: "tab") } ?? 0 }
    static var showForm: Bool { value { UserDefaults.standard.bool(forKey: "showForm") } ?? false }
    static var openDetail: Bool { value { UserDefaults.standard.bool(forKey: "openDetail") } ?? false }
    static var showCalendar: Bool { value { UserDefaults.standard.bool(forKey: "showCalendar") } ?? false }

    private static func value<T>(_ read: () -> T) -> T? {
        #if DEBUG
        return read()
        #else
        return nil
        #endif
    }
}

#if DEBUG
/// Debug-only sample data for screenshots: launch with `-seedDemo`.
enum DemoSeed {
    static var isRequested: Bool { ProcessInfo.processInfo.arguments.contains("-seedDemo") }

    @MainActor
    static func run(context: ModelContext, settings: AppSettings) {
        settings.hasOnboarded = true
        guard (try? context.fetchCount(FetchDescriptor<Occasion>())) == 0 else { return }
        let cal = Calendar.current
        func add(_ title: String, _ type: OccasionType, in days: Int, year: Int?, label: String = "", offsets: [ReminderOffset], notes: String = "") {
            let d = cal.date(byAdding: .day, value: days, to: cal.startOfDay(for: .now))!
            let c = cal.dateComponents([.day, .month, .year], from: d)
            context.insert(Occasion(
                title: title, type: type, customLabel: label, day: c.day!, month: c.month!,
                year: year.map { c.year! - $0 }, repeatsYearly: true, reminderHour: 9, reminderMinute: 0,
                notes: notes, offsets: offsets
            ))
        }
        let week = ReminderOffset(value: 1, unit: .week), day = ReminderOffset(value: 1, unit: .day)
        add("Mom's Birthday", .birthday, in: 0, year: 58, offsets: [day, .onTheDay])
        add("Liam's Graduation Dinner", .event, in: 1, year: nil, offsets: [day, .onTheDay])
        add("Maya & Leo", .anniversary, in: 2, year: 5, offsets: [week, day, .onTheDay])
        add("Kyoto Flight", .other, in: 10, year: nil, label: "Travel", offsets: [week, day, .onTheDay, ReminderOffset(value: 3, unit: .day)])
        add("Dad's 60th", .birthday, in: 13, year: 60, offsets: [week, day, .onTheDay],
            notes: "Book dinner table at Osteria for 7:00 PM. Pick up the espresso grinder gift and card from Mom.")
        add("Nora & Sam", .anniversary, in: 28, year: 2, offsets: [week, .onTheDay])
        add("Elena's Birthday", .birthday, in: 47, year: 29, offsets: [.onTheDay])
        try? context.save()
    }
}
#endif
