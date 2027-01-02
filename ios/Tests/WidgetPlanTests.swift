import XCTest
@testable import GunoiSantandrei

final class WidgetPlanTests: XCTestCase {
    private func moments(_ now: String, _ count: Int) throws -> [WidgetMoment] {
        try parseCalendar(naptarJson).widgetMoments(now: moment(now), count: count)
    }

    func testTurnsAtMidnightInSantandrei() throws {
        let plan = try moments("2027-01-05 15:20", 4)
        XCTAssertEqual(plan.map(\.start), [
            moment("2027-01-05 15:20"), moment("2027-01-06 00:00"), moment("2027-01-07 00:00"), moment("2027-01-08 00:00"),
        ])
        XCTAssertEqual(plan.map { $0.days.map(\.date.iso) }, [
            ["2027-01-06", "2027-01-07"], ["2027-01-06", "2027-01-07"], ["2027-01-07"], ["2027-01-13", "2027-01-14"],
        ])
    }

    func testMidnightIsRightWhenTheClocksChange() throws {
        // The night of 28 March 2027 is 23 hours long, that of 31 October is 25.
        for (now, hours) in [("2027-03-28 00:00", 23.0), ("2027-10-31 00:00", 25.0)] {
            let plan = try moments(now, 2)
            XCTAssertEqual(plan[1].start.timeIntervalSince(plan[0].start), hours * 3600)
        }
    }

    func testAfterTheLastKnownDayThereIsNothingToShow() throws {
        let plan = try moments("2027-12-30 08:00", 2)
        XCTAssertEqual(plan[0].days.map(\.date.iso), ["2027-12-30"])
        XCTAssertEqual(plan[1].days, [])
    }
}
