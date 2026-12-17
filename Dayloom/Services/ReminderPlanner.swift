import Foundation

struct PlannedReminder: Equatable {
    var id: String
    var fireDate: Date
    var title: String
    var body: String
    var occasionUID: String
}

enum ReminderPlanner {
    /// iOS keeps at most 64 pending local notifications per app.
    static let systemLimit = 64

    /// How many future occurrences of each yearly occasion to schedule.
    static let occurrencesPerOccasion = 2

    static func plan(
        _ occasions: [OccasionInfo],
        now: Date = .now,
        showAge: Bool = true,
        limit: Int = systemLimit,
        calendar: Calendar = .current
    ) -> [PlannedReminder] {
        var all: [PlannedReminder] = []
        for o in occasions {
            all += reminders(for: o, now: now, showAge: showAge, calendar: calendar)
        }
        // Soonest first, so when we hit the system cap the nearest reminders always win.
        all.sort { $0.fireDate < $1.fireDate }
        return Array(all.prefix(limit))
    }

    static func reminders(for o: OccasionInfo, now: Date, showAge: Bool, calendar: Calendar) -> [PlannedReminder] {
        let occurrences = o.date.occurrences(count: occurrencesPerOccasion, onOrAfter: now, calendar: calendar)
        var result: [PlannedReminder] = []
        for occurrence in occurrences {
            for offset in o.offsets.tidied {
                let day = offset.fireDay(for: occurrence, calendar: calendar)
                guard let fire = calendar.date(bySettingHour: o.hour, minute: o.minute, second: 0, of: day),
                      fire > now else { continue }
                let year = calendar.component(.year, from: occurrence)
                result.append(PlannedReminder(
                    id: "dayloom.\(o.uid).\(year).\(offset.id)",
                    fireDate: fire,
                    title: "\(o.type.emoji) \(o.title)",
                    body: body(for: o, offset: offset, occurrence: occurrence, showAge: showAge, calendar: calendar),
                    occasionUID: o.uid
                ))
            }
        }
        return result
    }

    static func body(for o: OccasionInfo, offset: ReminderOffset, occurrence: Date, showAge: Bool, calendar: Calendar) -> String {
        let lead: String
        if offset.isOnTheDay {
            lead = "Today"
        } else if offset.value == 1, offset.unit == .day {
            lead = "Tomorrow"
        } else {
            let f = DateFormatter()
            f.calendar = calendar
            f.locale = calendar.locale ?? .current
            f.setLocalizedDateFormatFromTemplate("EEEdMMM")
            lead = "\(offset.leadText) (\(f.string(from: occurrence)))"
        }
        if let m = o.milestone(on: occurrence, showAge: showAge, calendar: calendar) {
            return "\(lead) · \(m)"
        }
        return lead
    }
}
