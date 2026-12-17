import SwiftUI
import WidgetKit

struct OccasionEntry: TimelineEntry {
    let date: Date
    let items: [WidgetSnapshot.Upcoming]
    let showAge: Bool
}

struct OccasionProvider: TimelineProvider {
    private static let maxItems = 5

    func placeholder(in context: Context) -> OccasionEntry { sample() }

    func getSnapshot(in context: Context, completion: @escaping (OccasionEntry) -> Void) {
        completion(context.isPreview ? sample() : entry(for: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<OccasionEntry>) -> Void) {
        let now = Date.now
        // The countdowns only change at midnight, so refresh then.
        let midnight = Calendar.current.nextDate(
            after: now, matching: DateComponents(hour: 0, minute: 1), matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(6 * 3600)
        completion(Timeline(entries: [entry(for: now)], policy: .after(midnight)))
    }

    private func entry(for date: Date) -> OccasionEntry {
        let snapshot = WidgetSnapshot.load()
        return OccasionEntry(date: date, items: snapshot.upcoming(from: date, limit: Self.maxItems), showAge: snapshot.showAge)
    }

    /// Sample data for the widget gallery.
    private func sample() -> OccasionEntry {
        let cal = Calendar.current
        func occasion(_ title: String, _ type: OccasionType, in days: Int, year: Int?, label: String = "") -> WidgetOccasion {
            let d = cal.date(byAdding: .day, value: days, to: .now) ?? .now
            let c = cal.dateComponents([.day, .month], from: d)
            return WidgetOccasion(id: title, title: title, typeRaw: type.rawValue, customLabel: label,
                                  day: c.day ?? 1, month: c.month ?? 1, year: year, repeatsYearly: true)
        }
        let year = cal.component(.year, from: .now)
        let snapshot = WidgetSnapshot(occasions: [
            occasion("Mom's Birthday", .birthday, in: 0, year: year - 58),
            occasion("Liam's Graduation Dinner", .event, in: 1, year: nil),
            occasion("Maya & Leo", .anniversary, in: 2, year: year - 5),
            occasion("Kyoto Flight", .other, in: 10, year: nil, label: "Travel"),
            occasion("Dad's 60th", .birthday, in: 13, year: year - 60),
        ], showAge: true)
        return OccasionEntry(date: .now, items: snapshot.upcoming(from: .now, limit: Self.maxItems), showAge: true)
    }
}

struct DayloomWidget: Widget {
    let kind = "DayloomUpcoming"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OccasionProvider()) { entry in
            UpcomingWidgetView(entry: entry)
                .containerBackground(for: .widget) { Theme.backdrop }
        }
        .configurationDisplayName("Upcoming")
        .description("See your next birthdays, anniversaries and events.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct DayloomWidgets: WidgetBundle {
    var body: some Widget { DayloomWidget() }
}
