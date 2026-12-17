import Foundation

/// The calendar day of an occasion. Year is optional (unknown birth year etc).
struct OccasionDate: Equatable {
    var day: Int
    var month: Int
    var year: Int?
    var repeatsYearly: Bool

    /// A one-off occasion needs a year; without one we can only treat it as yearly.
    private var isYearly: Bool { repeatsYearly || year == nil }

    func date(inYear y: Int, calendar: Calendar = .current) -> Date {
        var c = DateComponents(year: y, month: month, day: 1)
        let first = calendar.date(from: c) ?? Date()
        let maxDay = calendar.range(of: .day, in: .month, for: first)?.count ?? 28
        c.day = min(day, maxDay) // 29 Feb falls back to 28 Feb in non-leap years
        return calendar.date(from: c) ?? first
    }

    /// The occurrence that falls in the same month as `monthStart`, if any (used by the calendar view).
    func occurrence(inMonthOf monthStart: Date, calendar: Calendar = .current) -> Date? {
        let y = calendar.component(.year, from: monthStart)
        guard calendar.component(.month, from: monthStart) == month else { return nil }
        if !isYearly, let year { return year == y ? date(inYear: y, calendar: calendar) : nil }
        if let year, y < year { return nil }
        return date(inYear: y, calendar: calendar)
    }

    /// Next occurrence on or after `today` (start of day), or `nil` if a one-off is in the past.
    func nextOccurrence(onOrAfter today: Date, calendar: Calendar = .current) -> Date? {
        occurrences(count: 1, onOrAfter: today, calendar: calendar).first
    }

    func occurrences(count: Int, onOrAfter today: Date, calendar: Calendar = .current) -> [Date] {
        let start = calendar.startOfDay(for: today)
        if !isYearly, let year {
            let d = date(inYear: year, calendar: calendar)
            return d >= start ? [d] : []
        }
        let currentYear = calendar.component(.year, from: start)
        var result: [Date] = []
        var y = currentYear
        while result.count < count, y <= currentYear + count + 1 {
            let d = date(inYear: y, calendar: calendar)
            if d >= start { result.append(d) }
            y += 1
        }
        return result
    }
}

/// A plain-value snapshot of an `Occasion`, safe to use anywhere (and in tests).
struct OccasionInfo: Equatable {
    var uid: String
    var title: String
    var type: OccasionType
    var customLabel: String
    var date: OccasionDate
    var hour: Int
    var minute: Int
    var offsets: [ReminderOffset]

    /// "Turns 58" / "5th anniversary" for a given occurrence, or `nil` when it doesn't apply.
    func milestone(on occurrence: Date, showAge: Bool = true, calendar: Calendar = .current) -> String? {
        guard let year = date.year, date.repeatsYearly else { return nil }
        let n = calendar.component(.year, from: occurrence) - year
        guard n > 0 else { return nil }
        switch type {
        case .birthday: return showAge ? "Turns \(n)" : nil
        case .anniversary: return "\(Ordinal.string(n)) anniversary"
        default: return nil
        }
    }

    /// Label used in row subtitles: milestone if there is one, otherwise the type / custom label.
    func detail(on occurrence: Date, showAge: Bool = true, calendar: Calendar = .current) -> String {
        if let m = milestone(on: occurrence, showAge: showAge, calendar: calendar) { return m }
        switch type {
        case .birthday, .anniversary: return type.title
        case .event: return "Event"
        case .other: return customLabel.isEmpty ? "Reminder" : customLabel
        }
    }
}

enum Ordinal {
    static func string(_ n: Int) -> String {
        let mod100 = n % 100
        if (11...13).contains(mod100) { return "\(n)th" }
        switch n % 10 {
        case 1: return "\(n)st"
        case 2: return "\(n)nd"
        case 3: return "\(n)rd"
        default: return "\(n)th"
        }
    }
}

enum Countdown {
    static func days(from today: Date, to date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// "Today", "Tomorrow", "in 12 days", "in 4 weeks", "in 3 months"
    static func badge(from today: Date, to date: Date, calendar: Calendar = .current) -> String {
        let d = days(from: today, to: date, calendar: calendar)
        switch d {
        case ..<1: return "Today"
        case 1: return "Tomorrow"
        case 2..<14: return "in \(d) days"
        case 14..<42: return "in \(d / 7) weeks"
        default:
            let m = calendar.dateComponents([.month], from: calendar.startOfDay(for: today), to: calendar.startOfDay(for: date)).month ?? 1
            return "in \(max(m, 1)) \(max(m, 1) == 1 ? "month" : "months")"
        }
    }

    /// Detail-screen headline: "13 days to go", "Today", "Tomorrow".
    static func headline(from today: Date, to date: Date, calendar: Calendar = .current) -> String {
        let d = days(from: today, to: date, calendar: calendar)
        switch d {
        case ..<1: return "Today"
        case 1: return "Tomorrow"
        default: return "\(d) days to go"
        }
    }
}

enum UpcomingSection: Int, CaseIterable, Identifiable {
    case today, thisWeek, thisMonth, later

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .today: return "Today"
        case .thisWeek: return "This week"
        case .thisMonth: return "This month"
        case .later: return "Later"
        }
    }

    static func section(from today: Date, to date: Date, calendar: Calendar = .current) -> UpcomingSection {
        let d = Countdown.days(from: today, to: date, calendar: calendar)
        if d <= 0 { return .today }
        if d <= 7 { return .thisWeek }
        if calendar.isDate(date, equalTo: today, toGranularity: .month) { return .thisMonth }
        return .later
    }
}
