import Foundation

/// One occasion as the Home Screen widget needs it. Compiled into both the app and the widget extension.
struct WidgetOccasion: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var typeRaw: String
    var customLabel: String
    var day: Int
    var month: Int
    var year: Int?
    var repeatsYearly: Bool
}

/// What the app hands to the widget through the shared App Group container. The widget works out
/// "what is next" itself each day, so it stays correct even if the app is not opened for a while.
struct WidgetSnapshot: Codable, Equatable {
    var occasions: [WidgetOccasion]
    var showAge: Bool

    static let appGroup = "group.com.abijiths.dayloom"
    static let fileName = "widget-snapshot.json"
    static let empty = WidgetSnapshot(occasions: [], showAge: true)

    struct Upcoming: Identifiable, Equatable {
        var info: OccasionInfo
        var date: Date
        var id: String { info.uid }
    }

    /// The next occurrence of each occasion on or after `today`, soonest first.
    func upcoming(from today: Date, limit: Int, calendar: Calendar = .current) -> [Upcoming] {
        let start = calendar.startOfDay(for: today)
        return occasions
            .compactMap { o -> Upcoming? in
                let info = OccasionInfo(
                    uid: o.id,
                    title: o.title,
                    type: OccasionType(rawValue: o.typeRaw) ?? .other,
                    customLabel: o.customLabel,
                    date: OccasionDate(day: o.day, month: o.month, year: o.year, repeatsYearly: o.repeatsYearly),
                    hour: 9,
                    minute: 0,
                    offsets: []
                )
                guard let next = info.date.nextOccurrence(onOrAfter: start, calendar: calendar) else { return nil }
                return Upcoming(info: info, date: next)
            }
            .sorted { ($0.date, $0.info.title) < ($1.date, $1.info.title) }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: Storage

    private static var fileURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?.appending(path: fileName)
    }

    func encoded() throws -> Data { try JSONEncoder().encode(self) }

    static func decode(_ data: Data) -> WidgetSnapshot {
        (try? JSONDecoder().decode(WidgetSnapshot.self, from: data)) ?? .empty
    }

    /// Readable after the first unlock so the widget can refresh while the phone is locked.
    func save() {
        guard let url = Self.fileURL, let data = try? encoded() else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func load() -> WidgetSnapshot {
        guard let url = fileURL, let data = try? Data(contentsOf: url) else { return .empty }
        return decode(data)
    }
}
