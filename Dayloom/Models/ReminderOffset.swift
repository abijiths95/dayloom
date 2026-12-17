import Foundation

/// "How long before the occasion should I be reminded?" `value == 0` means on the day itself.
struct ReminderOffset: Codable, Hashable, Identifiable {
    enum Unit: String, Codable, CaseIterable, Identifiable {
        case day, week, month

        var id: String { rawValue }

        func noun(for value: Int) -> String {
            value == 1 ? rawValue : rawValue + "s"
        }

        /// Rough length in days, used only for ordering.
        var approxDays: Int {
            switch self {
            case .day: return 1
            case .week: return 7
            case .month: return 30
            }
        }
    }

    var value: Int
    var unit: Unit

    var id: String { "\(value)\(unit.rawValue)" }
    var isOnTheDay: Bool { value == 0 }
    var approxDays: Int { value * unit.approxDays }

    /// Folds "7 days" into "1 week" so equivalent reminders are not duplicated.
    var normalized: ReminderOffset {
        if unit == .day, value > 0, value % 7 == 0 {
            return ReminderOffset(value: value / 7, unit: .week)
        }
        return self
    }

    /// "On the day", "1 day before", "2 weeks before"
    var label: String {
        isOnTheDay ? "On the day" : "\(value) \(unit.noun(for: value)) before"
    }

    /// "In 1 week" – used in notification text.
    var leadText: String {
        "In \(value) \(unit.noun(for: value))"
    }

    /// The calendar day this reminder fires on for an occasion that happens on `eventDay`.
    func fireDay(for eventDay: Date, calendar: Calendar = .current) -> Date {
        switch unit {
        case .day:
            return calendar.date(byAdding: .day, value: -value, to: eventDay) ?? eventDay
        case .week:
            return calendar.date(byAdding: .day, value: -value * 7, to: eventDay) ?? eventDay
        case .month:
            return calendar.date(byAdding: .month, value: -value, to: eventDay) ?? eventDay
        }
    }

    static let onTheDay = ReminderOffset(value: 0, unit: .day)

    static let presets: [ReminderOffset] = [
        .onTheDay,
        ReminderOffset(value: 1, unit: .day),
        ReminderOffset(value: 2, unit: .day),
        ReminderOffset(value: 3, unit: .day),
        ReminderOffset(value: 1, unit: .week),
        ReminderOffset(value: 2, unit: .week),
        ReminderOffset(value: 1, unit: .month),
    ]
}

extension Array where Element == ReminderOffset {
    /// De-duplicated and ordered furthest-first (1 month before ... on the day).
    var tidied: [ReminderOffset] {
        var seen = Set<ReminderOffset>()
        return map(\.normalized)
            .filter { seen.insert($0).inserted }
            .sorted { $0.approxDays > $1.approxDays }
    }
}
