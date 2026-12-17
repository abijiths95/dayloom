import Foundation
import SwiftData

@Model
final class Occasion {
    var uid: String
    var title: String
    var typeRaw: String
    /// Free-text label shown for the "Other" type (e.g. "Travel").
    var customLabel: String
    var day: Int
    var month: Int
    /// `nil` when the year is unknown (no age / anniversary count is shown).
    var year: Int?
    var repeatsYearly: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var notes: String
    var offsets: [ReminderOffset]
    var createdAt: Date

    init(
        uid: String = UUID().uuidString,
        title: String,
        type: OccasionType,
        customLabel: String = "",
        day: Int,
        month: Int,
        year: Int?,
        repeatsYearly: Bool,
        reminderHour: Int,
        reminderMinute: Int,
        notes: String = "",
        offsets: [ReminderOffset],
        createdAt: Date = .now
    ) {
        self.uid = uid
        self.title = title
        self.typeRaw = type.rawValue
        self.customLabel = customLabel
        self.day = day
        self.month = month
        self.year = year
        self.repeatsYearly = repeatsYearly
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.notes = notes
        self.offsets = offsets.tidied
        self.createdAt = createdAt
    }

    var type: OccasionType {
        get { OccasionType(rawValue: typeRaw) ?? .other }
        set { typeRaw = newValue.rawValue }
    }

    /// A plain value copy used by the date maths and the reminder planner.
    var info: OccasionInfo {
        OccasionInfo(
            uid: uid,
            title: title,
            type: type,
            customLabel: customLabel,
            date: OccasionDate(day: day, month: month, year: year, repeatsYearly: repeatsYearly),
            hour: reminderHour,
            minute: reminderMinute,
            offsets: offsets
        )
    }
}
