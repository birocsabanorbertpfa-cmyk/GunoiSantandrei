import XCTest
@testable import GunoiSantandrei

/// Checks naptar.json against the rhythm printed on the official 2027 calendar, to catch typos.
final class CalendarDataTests: XCTestCase {
    private var calendar: PickupCalendar!

    override func setUpWithError() throws {
        calendar = try parseCalendar(naptarJson)
    }

    private func check(
        _ type: WasteType, _ first: String, _ last: String, count: Int, everyDays: Int, weekday: Int,
        line: UInt = #line
    ) {
        let dates = calendar.days.filter { $0.date.year == 2027 && $0.types.contains(type) }.map(\.date)
        XCTAssertEqual(dates.first, day(first), line: line)
        XCTAssertEqual(dates.last, day(last), line: line)
        XCTAssertEqual(dates.count, count, line: line)
        XCTAssertTrue(dates.allSatisfy { $0.weekday == weekday }, line: line)
        for (a, b) in zip(dates, dates.dropFirst()) {
            XCTAssertEqual(a.days(until: b), everyDays, "\(type) after \(a.iso)", line: line)
        }
    }

    func testPlastic() { check(.plastic, "2027-01-06", "2027-12-22", count: 26, everyDays: 14, weekday: 3) }
    func testPaper() { check(.paper, "2027-01-13", "2027-12-15", count: 13, everyDays: 28, weekday: 3) }
    func testGlass() { check(.glass, "2027-01-27", "2027-12-29", count: 5, everyDays: 84, weekday: 3) }
    func testTextile() { check(.textile, "2027-03-24", "2027-12-01", count: 4, everyDays: 84, weekday: 3) }
    func testResidual() { check(.residual, "2027-01-07", "2027-12-30", count: 52, everyDays: 7, weekday: 4) }

    func testOneKindPerDay() { XCTAssertTrue(calendar.days.allSatisfy { $0.types.count == 1 }) }
}
