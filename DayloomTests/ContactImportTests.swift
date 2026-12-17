import Contacts
import XCTest
@testable import Dayloom

final class ContactImportTests: XCTestCase {
    private func contact(
        first: String = "Asha", last: String = "Rao",
        birthday: DateComponents? = nil,
        dates: [(String, DateComponents)] = []
    ) -> CNContact {
        let c = CNMutableContact()
        c.givenName = first
        c.familyName = last
        c.birthday = birthday
        c.dates = dates.map { CNLabeledValue(label: $0.0, value: $0.1 as NSDateComponents as NSDateComponents) }
        return c
    }

    func testBirthdayWithYear() {
        let result = ContactCandidate.candidates(from: contact(birthday: DateComponents(year: 1990, month: 6, day: 3)))
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].type, .birthday)
        XCTAssertEqual(result[0].title, "Asha Rao")
        XCTAssertEqual([result[0].day, result[0].month, result[0].year ?? 0], [3, 6, 1990])
    }

    func testBirthdayWithoutYearKeepsYearNil() {
        let result = ContactCandidate.candidates(from: contact(birthday: DateComponents(month: 12, day: 25)))
        XCTAssertNil(result.first?.year)
    }

    func testPlaceholderYearIsTreatedAsUnknown() {
        // Contacts often store year 1604 (or 1) when the real year is not known.
        let a = ContactCandidate.candidates(from: contact(birthday: DateComponents(year: 1604, month: 2, day: 5)))
        XCTAssertNil(a.first?.year)
        let b = ContactCandidate.candidates(from: contact(birthday: DateComponents(year: 1, month: 2, day: 5)))
        XCTAssertNil(b.first?.year)
    }

    func testAnniversaryAndCustomDates() {
        let result = ContactCandidate.candidates(from: contact(dates: [
            (CNLabelDateAnniversary, DateComponents(year: 2015, month: 11, day: 20)),
            ("Graduation", DateComponents(month: 5, day: 9)),
        ]))
        XCTAssertEqual(result.map(\.type), [.anniversary, .other])
        XCTAssertEqual(result[0].title, "Asha Rao’s anniversary")
        XCTAssertEqual(result[1].customLabel, "Graduation")
        XCTAssertEqual(result[1].title, "Asha Rao’s graduation")
    }

    func testInvalidDatesAreSkipped() {
        let result = ContactCandidate.candidates(from: contact(birthday: DateComponents(month: 13, day: 40)))
        XCTAssertTrue(result.isEmpty)
    }

    func testContactWithoutNameIsSkipped() {
        let result = ContactCandidate.candidates(from: contact(first: "", last: "", birthday: DateComponents(month: 1, day: 1)))
        XCTAssertTrue(result.isEmpty)
    }

    func testDuplicateKeyIgnoresCaseAndSpaces() {
        XCTAssertEqual(
            ContactCandidate.key(type: .birthday, day: 3, month: 6, title: " Asha Rao "),
            ContactCandidate.key(type: .birthday, day: 3, month: 6, title: "asha rao")
        )
    }

    func testIdsAreStableSoReimportIsRecognised() {
        let c = contact(birthday: DateComponents(year: 1990, month: 6, day: 3))
        XCTAssertEqual(ContactCandidate.candidates(from: c)[0].id, ContactCandidate.candidates(from: c)[0].id)
    }
}
