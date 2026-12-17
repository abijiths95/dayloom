import Foundation
import SwiftData

/// What a backup file says about itself, so it can be checked before restoring.
struct BackupInfo: Equatable {
    var createdAt: Date?
    var occasionCount: Int
}

enum BackupError: Error, Equatable {
    /// The file is not a Dayloom backup.
    case unreadable
}

/// One occasion as stored in a backup file.
struct BackupOccasion: Codable, Equatable {
    var uid: String
    var title: String
    var typeRaw: String
    var customLabel: String
    var day: Int
    var month: Int
    var year: Int?
    var repeatsYearly: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var notes: String
    var offsets: [ReminderOffset]
    var createdAt: Date

    init(_ o: Occasion) {
        uid = o.uid
        title = o.title
        typeRaw = o.typeRaw
        customLabel = o.customLabel
        day = o.day
        month = o.month
        year = o.year
        repeatsYearly = o.repeatsYearly
        reminderHour = o.reminderHour
        reminderMinute = o.reminderMinute
        notes = o.notes
        offsets = o.offsets
        createdAt = o.createdAt
    }

    /// A backup file is user-supplied input, so only well-formed entries are restored.
    var isValid: Bool {
        !uid.isEmpty
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (1...12).contains(month)
            && (1...31).contains(day)
            && (0...23).contains(reminderHour)
            && (0...59).contains(reminderMinute)
            && offsets.allSatisfy { (0...365).contains($0.value) }
    }

    func makeOccasion() -> Occasion {
        Occasion(
            uid: uid,
            title: title,
            type: OccasionType(rawValue: typeRaw) ?? .other,
            customLabel: customLabel,
            day: day,
            month: month,
            year: year,
            repeatsYearly: repeatsYearly,
            reminderHour: reminderHour,
            reminderMinute: reminderMinute,
            notes: notes,
            offsets: offsets,
            createdAt: createdAt
        )
    }
}

/// The JSON document written by a backup.
struct BackupFile: Codable {
    var version = 1
    var createdAt: Date?
    var occasions: [BackupOccasion]

    static let fileName = "Dayloom-Backup.json"

    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    private static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    static func data(for occasions: [Occasion], now: Date = .now) throws -> Data {
        try encoder.encode(BackupFile(createdAt: now, occasions: occasions.map(BackupOccasion.init)))
    }

    static func decode(_ data: Data) throws -> BackupFile {
        do {
            return try decoder.decode(BackupFile.self, from: data)
        } catch {
            throw BackupError.unreadable
        }
    }

    /// Reads the details of a backup without restoring it.
    static func inspect(_ data: Data) throws -> BackupInfo {
        let file = try decode(data)
        return BackupInfo(createdAt: file.createdAt, occasionCount: file.occasions.filter(\.isValid).count)
    }

    /// Adds the occasions from a backup that are not already here (matched by id), so restoring
    /// never overwrites or duplicates anything. Returns how many were added.
    @discardableResult
    static func restore(_ data: Data, into context: ModelContext) throws -> Int {
        let file = try decode(data)
        var known = Set(((try? context.fetch(FetchDescriptor<Occasion>())) ?? []).map(\.uid))
        var added = 0
        for entry in file.occasions where entry.isValid && !known.contains(entry.uid) {
            known.insert(entry.uid)
            context.insert(entry.makeOccasion())
            added += 1
        }
        if added > 0 { try context.save() }
        return added
    }
}
