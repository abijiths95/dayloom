import Contacts
import Foundation

/// A birthday, anniversary or other date found on a contact, ready to become an `Occasion`.
struct ContactCandidate: Identifiable, Equatable, Sendable {
    var id: String
    var title: String
    var type: OccasionType
    var customLabel: String
    var day: Int
    var month: Int
    var year: Int?

    /// Used to spot occasions that are already in the app even if they were typed in by hand.
    var duplicateKey: String { Self.key(type: type, day: day, month: month, title: title) }

    static func key(type: OccasionType, day: Int, month: Int, title: String) -> String {
        "\(type.rawValue)|\(month)|\(day)|\(title.trimmingCharacters(in: .whitespaces).lowercased())"
    }

    /// Keys a contact fetch must request for `candidates(from:)` to work.
    static var requiredKeys: [CNKeyDescriptor] {
        [
            CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
            CNContactOrganizationNameKey as CNKeyDescriptor,
            CNContactBirthdayKey as CNKeyDescriptor,
            CNContactDatesKey as CNKeyDescriptor,
        ]
    }

    /// Birthday and special dates (anniversary and custom) on one contact.
    static func candidates(from contact: CNContact) -> [ContactCandidate] {
        let name = (CNContactFormatter.string(from: contact, style: .fullName) ?? contact.organizationName)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return [] }

        var result: [ContactCandidate] = []

        if contact.isKeyAvailable(CNContactBirthdayKey), let b = contact.birthday, let p = parts(b) {
            result.append(ContactCandidate(
                id: "contact.\(contact.identifier).birthday",
                title: name, type: .birthday, customLabel: "", day: p.day, month: p.month, year: p.year
            ))
        }

        if contact.isKeyAvailable(CNContactDatesKey) {
            for entry in contact.dates {
                guard let p = parts(entry.value as DateComponents) else { continue }
                if entry.label == CNLabelDateAnniversary {
                    result.append(ContactCandidate(
                        id: "contact.\(contact.identifier).anniversary.\(p.month)-\(p.day)",
                        title: "\(name)’s anniversary", type: .anniversary, customLabel: "",
                        day: p.day, month: p.month, year: p.year
                    ))
                } else {
                    let label = entry.label.map { CNLabeledValue<NSDateComponents>.localizedString(forLabel: $0) } ?? "Special date"
                    result.append(ContactCandidate(
                        id: "contact.\(contact.identifier).\(label).\(p.month)-\(p.day)",
                        title: "\(name)’s \(label.lowercased())", type: .other, customLabel: label,
                        day: p.day, month: p.month, year: p.year
                    ))
                }
            }
        }
        return result
    }

    /// Reads every contact and returns what can be imported, in calendar order.
    static func loadAll(store: CNContactStore = CNContactStore()) throws -> [ContactCandidate] {
        var all: [ContactCandidate] = []
        let request = CNContactFetchRequest(keysToFetch: requiredKeys)
        try store.enumerateContacts(with: request) { contact, _ in
            all.append(contentsOf: candidates(from: contact))
        }
        return all.sorted { ($0.month, $0.day, $0.title) < ($1.month, $1.day, $1.title) }
    }

    /// Day, month and (when real) year. Contacts leave the year out, or use a placeholder, when it is unknown.
    static func parts(_ c: DateComponents) -> (day: Int, month: Int, year: Int?)? {
        guard let day = c.day, let month = c.month, (1...31).contains(day), (1...12).contains(month) else { return nil }
        if let cal = c.calendar, cal.identifier != .gregorian { return nil }
        let thisYear = Calendar.current.component(.year, from: .now)
        let year = c.year.flatMap { (1900...thisYear).contains($0) ? $0 : nil }
        return (day, month, year)
    }
}
