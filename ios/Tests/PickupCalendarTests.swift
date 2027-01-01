import XCTest
@testable import GunoiSantandrei

final class PickupCalendarTests: XCTestCase {
    private var calendar: PickupCalendar!

    override func setUpWithError() throws {
        calendar = try parseCalendar(naptarJson)
    }

    private func next(_ today: String) -> [PickupDay] { calendar.next(from: day(today)) }

    private func pickup(_ date: String, _ type: WasteType) -> PickupDay {
        PickupDay(date: day(date), types: [type])
    }

    func testNextShowsWednesdayAndThursdayTogether() {
        XCTAssertEqual(next("2027-01-02"), [pickup("2027-01-06", .plastic), pickup("2027-01-07", .residual)])
    }

    func testPickupDayItselfStillCounts() {
        XCTAssertEqual(next("2027-01-06").first, pickup("2027-01-06", .plastic))
        XCTAssertEqual(next("2027-01-07"), [pickup("2027-01-07", .residual)])
        XCTAssertEqual(next("2027-01-08").first, pickup("2027-01-13", .paper))
    }

    func testWeekWithoutWednesdayPickup() {
        XCTAssertEqual(next("2027-02-19"), [pickup("2027-02-25", .residual)])
    }

    func testNothingIsGuessedAfterTheLastKnownDay() {
        XCTAssertEqual(next("2027-12-30"), [pickup("2027-12-30", .residual)])
        XCTAssertEqual(next("2027-12-31"), [])
        XCTAssertFalse(calendar.hasData(for: day("2028-01-05")))
    }

    func testWeeksStartOnMonday() {
        let january = Month(2027, 1).weeks
        XCTAssertEqual(january.count, 5)
        XCTAssertTrue(january.allSatisfy { $0.count == 7 })
        XCTAssertNil(january[0][3])
        XCTAssertEqual(january[0][4]?.day, 1) // 1 January 2027 is a Friday
        XCTAssertEqual(Month(2027, 5).weeks.count, 6)
        XCTAssertEqual(Month(2027, 2).weeks.flatMap { $0 }.map { $0?.day }, Array(1...28))
    }

    func testMonthsTurnOverTheYear() {
        XCTAssertEqual(Month(2027, 12).adding(months: 1), Month(2028, 1))
        XCTAssertEqual(Month(2027, 1).adding(months: -1), Month(2026, 12))
        XCTAssertEqual(Month(2027, 11).months(until: Month(2028, 2)), 3)
    }

    func testDaysAreStrict() {
        for text in ["2027-02-29", "2027-13-01", "2027-1-06", " 2027-01-06", "2027-01-06T00", "+027-01-06", ""] {
            XCTAssertNil(Day(text), text)
        }
        XCTAssertNotNil(Day("2028-02-29"))
    }

    func testTodayIsTheDayInSantandrei() {
        // 23:30 UTC on the 5th is already 1:30 on the 6th there.
        XCTAssertEqual(Day(at: try! Date("2027-01-05T23:30:00Z", strategy: .iso8601)), day("2027-01-06"))
        XCTAssertEqual(Day(at: try! Date("2027-06-08T20:59:00Z", strategy: .iso8601)), day("2027-06-08"))
        XCTAssertEqual(Day(at: try! Date("2027-06-08T21:00:00Z", strategy: .iso8601)), day("2027-06-09"))
    }
}
