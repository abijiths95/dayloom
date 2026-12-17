import XCTest
@testable import Dayloom

final class ReminderLogicTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.locale = Locale(identifier: "en_US_POSIX")
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func info(
        type: OccasionType = .birthday,
        day: Int = 3, month: Int = 6, year: Int? = 1990,
        yearly: Bool = true,
        offsets: [ReminderOffset]
    ) -> OccasionInfo {
        OccasionInfo(uid: "u1", title: "Mom", type: type, customLabel: "",
                     date: OccasionDate(day: day, month: month, year: year, repeatsYearly: yearly),
                     hour: 9, minute: 0, offsets: offsets)
    }

    // MARK: ReminderOffset

    func testLabels() {
        XCTAssertEqual(ReminderOffset.onTheDay.label, "On the day")
        XCTAssertEqual(ReminderOffset(value: 1, unit: .day).label, "1 day before")
        XCTAssertEqual(ReminderOffset(value: 2, unit: .week).label, "2 weeks before")
        XCTAssertEqual(ReminderOffset(value: 1, unit: .month).label, "1 month before")
    }

    func testSevenDaysNormalisesToOneWeek() {
        XCTAssertEqual(ReminderOffset(value: 7, unit: .day).normalized, ReminderOffset(value: 1, unit: .week))
    }

    func testTidiedDedupesAndOrdersFurthestFirst() {
        let result = [
            ReminderOffset.onTheDay,
            ReminderOffset(value: 7, unit: .day),
            ReminderOffset(value: 1, unit: .week),
            ReminderOffset(value: 1, unit: .month),
            ReminderOffset(value: 1, unit: .day),
        ].tidied
        XCTAssertEqual(result.map(\.label), ["1 month before", "1 week before", "1 day before", "On the day"])
    }

    func testFireDayForEachUnit() {
        let event = date(2027, 6, 3)
        XCTAssertEqual(ReminderOffset.onTheDay.fireDay(for: event, calendar: cal), date(2027, 6, 3))
        XCTAssertEqual(ReminderOffset(value: 1, unit: .day).fireDay(for: event, calendar: cal), date(2027, 6, 2))
        XCTAssertEqual(ReminderOffset(value: 1, unit: .week).fireDay(for: event, calendar: cal), date(2027, 5, 27))
        XCTAssertEqual(ReminderOffset(value: 1, unit: .month).fireDay(for: event, calendar: cal), date(2027, 5, 3))
    }

    // MARK: OccasionDate

    func testNextOccurrenceThisYearAndNext() {
        let d = OccasionDate(day: 3, month: 6, year: 1990, repeatsYearly: true)
        XCTAssertEqual(d.nextOccurrence(onOrAfter: date(2027, 1, 1), calendar: cal), date(2027, 6, 3))
        XCTAssertEqual(d.nextOccurrence(onOrAfter: date(2027, 6, 3, 15), calendar: cal), date(2027, 6, 3), "today still counts")
        XCTAssertEqual(d.nextOccurrence(onOrAfter: date(2027, 6, 4), calendar: cal), date(2028, 6, 3))
    }

    func testLeapDayFallsBackToFeb28() {
        let d = OccasionDate(day: 29, month: 2, year: 2000, repeatsYearly: true)
        XCTAssertEqual(d.nextOccurrence(onOrAfter: date(2027, 1, 1), calendar: cal), date(2027, 2, 28))
        XCTAssertEqual(d.nextOccurrence(onOrAfter: date(2028, 1, 1), calendar: cal), date(2028, 2, 29))
    }

    func testOneOffInPastHasNoNextOccurrence() {
        let d = OccasionDate(day: 3, month: 6, year: 2020, repeatsYearly: false)
        XCTAssertNil(d.nextOccurrence(onOrAfter: date(2027, 1, 1), calendar: cal))
        let future = OccasionDate(day: 3, month: 6, year: 2027, repeatsYearly: false)
        XCTAssertEqual(future.nextOccurrence(onOrAfter: date(2027, 1, 1), calendar: cal), date(2027, 6, 3))
    }

    func testOneOffWithoutYearBehavesAsYearly() {
        let d = OccasionDate(day: 3, month: 6, year: nil, repeatsYearly: false)
        XCTAssertEqual(d.nextOccurrence(onOrAfter: date(2027, 7, 1), calendar: cal), date(2028, 6, 3))
    }

    func testOccurrenceInMonthForCalendar() {
        let d = OccasionDate(day: 3, month: 6, year: 1990, repeatsYearly: true)
        XCTAssertEqual(d.occurrence(inMonthOf: date(2027, 6, 1), calendar: cal), date(2027, 6, 3))
        XCTAssertNil(d.occurrence(inMonthOf: date(2027, 7, 1), calendar: cal))
        XCTAssertNil(d.occurrence(inMonthOf: date(1980, 6, 1), calendar: cal), "before the start year")
    }

    // MARK: Milestones & countdown

    func testMilestones() {
        let birthday = info(offsets: [])
        XCTAssertEqual(birthday.milestone(on: date(2027, 6, 3), calendar: cal), "Turns 37")
        XCTAssertNil(birthday.milestone(on: date(2027, 6, 3), showAge: false, calendar: cal))
        let anniv = info(type: .anniversary, year: 2022, offsets: [])
        XCTAssertEqual(anniv.milestone(on: date(2027, 6, 3), calendar: cal), "5th anniversary")
        XCTAssertNil(info(year: nil, offsets: []).milestone(on: date(2027, 6, 3), calendar: cal))
    }

    func testOrdinals() {
        XCTAssertEqual([1, 2, 3, 4, 11, 12, 13, 21, 22, 101, 111].map(Ordinal.string),
                       ["1st", "2nd", "3rd", "4th", "11th", "12th", "13th", "21st", "22nd", "101st", "111th"])
    }

    func testCountdownBadges() {
        let today = date(2026, 12, 17)
        XCTAssertEqual(Countdown.badge(from: today, to: date(2026, 12, 17), calendar: cal), "Today")
        XCTAssertEqual(Countdown.badge(from: today, to: date(2026, 12, 18), calendar: cal), "Tomorrow")
        XCTAssertEqual(Countdown.badge(from: today, to: date(2026, 12, 19), calendar: cal), "in 2 days")
        XCTAssertEqual(Countdown.badge(from: today, to: date(2026, 12, 30), calendar: cal), "in 13 days")
        XCTAssertEqual(Countdown.badge(from: today, to: date(2027, 1, 14), calendar: cal), "in 4 weeks")
        XCTAssertEqual(Countdown.badge(from: today, to: date(2027, 2, 2), calendar: cal), "in 1 month")
        XCTAssertEqual(Countdown.badge(from: today, to: date(2027, 3, 21), calendar: cal), "in 3 months")
    }

    func testUpcomingSections() {
        let today = date(2026, 12, 17)
        func s(_ d: Date) -> UpcomingSection { UpcomingSection.section(from: today, to: d, calendar: cal) }
        XCTAssertEqual(s(date(2026, 12, 17)), .today)
        XCTAssertEqual(s(date(2026, 12, 24)), .thisWeek)
        XCTAssertEqual(s(date(2026, 12, 30)), .thisMonth)
        XCTAssertEqual(s(date(2027, 1, 14)), .later)
    }

    // MARK: Planner

    func testPlanProducesOneNotificationPerOffset() {
        let o = info(offsets: [.onTheDay, ReminderOffset(value: 1, unit: .day), ReminderOffset(value: 1, unit: .week), ReminderOffset(value: 1, unit: .month)])
        let now = date(2027, 1, 1)
        let plan = ReminderPlanner.reminders(for: o, now: now, showAge: true, calendar: cal)
            .filter { $0.fireDate < date(2028, 1, 1) }
        XCTAssertEqual(plan.map(\.fireDate).sorted(), [
            date(2027, 5, 3, 9), date(2027, 5, 27, 9), date(2027, 6, 2, 9), date(2027, 6, 3, 9),
        ])
    }

    func testPlanSkipsRemindersAlreadyInThePast() {
        let o = info(offsets: [ReminderOffset(value: 1, unit: .month), .onTheDay])
        // The 1-month-before reminder (3 May) has passed; only "on the day" remains for this year.
        let plan = ReminderPlanner.reminders(for: o, now: date(2027, 5, 20), showAge: true, calendar: cal)
            .filter { $0.fireDate < date(2028, 1, 1) }
        XCTAssertEqual(plan.map(\.fireDate), [date(2027, 6, 3, 9)])
    }

    func testPlanSkipsTodaysReminderIfTimeHasPassed() {
        let o = info(offsets: [.onTheDay])
        let plan = ReminderPlanner.reminders(for: o, now: date(2027, 6, 3, 10), showAge: true, calendar: cal)
        XCTAssertFalse(plan.contains { $0.fireDate == date(2027, 6, 3, 9) })
    }

    func testPlanRespectsSystemLimitAndKeepsSoonest() {
        let many = (1...40).map { i in
            OccasionInfo(uid: "u\(i)", title: "T\(i)", type: .event, customLabel: "",
                         date: OccasionDate(day: (i % 28) + 1, month: (i % 12) + 1, year: nil, repeatsYearly: true),
                         hour: 9, minute: 0, offsets: [.onTheDay, ReminderOffset(value: 1, unit: .day)])
        }
        let plan = ReminderPlanner.plan(many, now: date(2027, 1, 1), calendar: cal)
        XCTAssertEqual(plan.count, ReminderPlanner.systemLimit)
        XCTAssertEqual(plan.map(\.fireDate), plan.map(\.fireDate).sorted())
        XCTAssertEqual(Set(plan.map(\.id)).count, plan.count, "identifiers must be unique")
    }

    func testNotificationText() {
        let o = info(offsets: [])
        let occ = date(2027, 6, 3)
        func body(_ off: ReminderOffset) -> String {
            ReminderPlanner.body(for: o, offset: off, occurrence: occ, showAge: true, calendar: cal)
        }
        XCTAssertEqual(body(.onTheDay), "Today · Turns 37")
        XCTAssertEqual(body(ReminderOffset(value: 1, unit: .day)), "Tomorrow · Turns 37")
        XCTAssertEqual(body(ReminderOffset(value: 1, unit: .week)), "In 1 week (Thu, Jun 3) · Turns 37")
    }
}
