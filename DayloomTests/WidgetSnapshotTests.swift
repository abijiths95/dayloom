import XCTest
@testable import Dayloom

final class WidgetSnapshotTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d))!
    }

    private func occasion(_ title: String, day: Int, month: Int, year: Int? = nil, yearly: Bool = true) -> WidgetOccasion {
        WidgetOccasion(id: title, title: title, typeRaw: "birthday", customLabel: "",
                       day: day, month: month, year: year, repeatsYearly: yearly)
    }

    func testUpcomingIsSortedSoonestFirstAndRollsIntoNextYear() {
        let snapshot = WidgetSnapshot(occasions: [
            occasion("Jan", day: 5, month: 1),
            occasion("Dec", day: 20, month: 12),
            occasion("Today", day: 17, month: 12),
        ], showAge: true)
        let result = snapshot.upcoming(from: date(2026, 12, 17), limit: 5, calendar: cal)
        XCTAssertEqual(result.map(\.info.title), ["Today", "Dec", "Jan"])
        XCTAssertEqual(result.last?.date, date(2027, 1, 5))
    }

    func testLimitIsApplied() {
        let snapshot = WidgetSnapshot(occasions: (1...6).map { occasion("O\($0)", day: $0, month: 3) }, showAge: true)
        XCTAssertEqual(snapshot.upcoming(from: date(2026, 1, 1), limit: 3, calendar: cal).count, 3)
    }

    func testPastOneOffIsDropped() {
        let snapshot = WidgetSnapshot(occasions: [occasion("Old", day: 1, month: 2, year: 2020, yearly: false)], showAge: true)
        XCTAssertTrue(snapshot.upcoming(from: date(2026, 12, 17), limit: 5, calendar: cal).isEmpty)
    }

    func testSnapshotRoundTripsThroughJSON() throws {
        let snapshot = WidgetSnapshot(occasions: [occasion("Mum", day: 3, month: 6, year: 1960)], showAge: false)
        XCTAssertEqual(WidgetSnapshot.decode(try snapshot.encoded()), snapshot)
    }

    func testUnreadableDataFallsBackToEmpty() {
        XCTAssertEqual(WidgetSnapshot.decode(Data("nope".utf8)), .empty)
    }
}
