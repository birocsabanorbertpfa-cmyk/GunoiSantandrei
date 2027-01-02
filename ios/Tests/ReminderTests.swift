import UserNotifications
import XCTest
@testable import GunoiSantandrei

final class ReminderTests: XCTestCase {
    private var calendar: PickupCalendar!
    private let evening = ClockTime(hour: 19, minute: 0)

    override func setUpWithError() throws {
        calendar = try parseCalendar(naptarJson)
    }

    private func check(
        now: String, reminded: String? = nil, time: ClockTime? = nil, rings: String?, about: String?,
        line: UInt = #line
    ) {
        let next = calendar.reminders(
            now: moment(now), time: time ?? evening, remindedUntil: reminded.map(day), limit: 1
        ).first
        XCTAssertEqual(next?.at, rings.map(moment), line: line)
        XCTAssertEqual(next?.day.date, about.map(day), line: line)
    }

    func testRingsTheEveningBefore() {
        check(now: "2027-01-02 10:00", rings: "2027-01-05 19:00", about: "2027-01-06")
    }

    func testMovesOnOnlyAfterItHasRung() {
        check(now: "2027-01-05 19:10", rings: "2027-01-05 19:00", about: "2027-01-06")
        check(now: "2027-01-05 19:10", reminded: "2027-01-06", rings: "2027-01-06 19:00", about: "2027-01-07")
        check(now: "2027-01-06 19:20", reminded: "2027-01-07", rings: "2027-01-12 19:00", about: "2027-01-13")
    }

    func testOnThePickupDayItIsTooLate() {
        check(now: "2027-01-06 06:00", rings: "2027-01-06 19:00", about: "2027-01-07")
    }

    func testFollowsTheChosenTime() {
        check(
            now: "2027-01-02 10:00", time: ClockTime(hour: 21, minute: 30),
            rings: "2027-01-05 21:30", about: "2027-01-06"
        )
    }

    func testAnOldMarkDoesNotHoldItBack() {
        check(now: "2027-06-04 10:00", reminded: "2027-01-07", rings: "2027-06-08 19:00", about: "2027-06-09")
    }

    func testStaysSilentWhenNothingIsKnown() {
        check(now: "2027-12-29 10:00", reminded: "2027-12-29", rings: "2027-12-29 19:00", about: "2027-12-30")
        check(now: "2027-12-29 19:30", reminded: "2027-12-30", rings: nil, about: nil)
        check(now: "2027-12-31 10:00", rings: nil, about: nil)
    }

    func testEveryPickupGetsItsOwnReminder() {
        let all = calendar.reminders(now: moment("2027-01-01 10:00"), time: evening, remindedUntil: nil, limit: 1000)
        XCTAssertEqual(all.map(\.day), calendar.days)
        XCTAssertTrue(all.allSatisfy { santandrei.component(.hour, from: $0.at) == 19 })
        let some = calendar.reminders(now: moment("2027-01-01 10:00"), time: evening, remindedUntil: nil, limit: 60)
        XCTAssertEqual(some, Array(all.prefix(60)))
    }

    // MARK: What has been announced

    func testWhatWasDueCountsAsAnnounced() {
        var log = ReminderLog()
        log.plan(reminders(now: "2027-01-02 10:00"), now: moment("2027-01-02 10:00"))
        log.settle(now: moment("2027-01-05 18:59"))
        XCTAssertNil(log.remindedUntil)

        log.plan(reminders(now: "2027-01-05 18:59"), now: moment("2027-01-05 18:59"))
        log.settle(now: moment("2027-01-05 19:00"))
        XCTAssertEqual(log.remindedUntil, day("2027-01-06"))

        // Turned off: nothing planned, nothing more announced, nothing forgotten.
        log.settle(now: moment("2027-02-01 10:00"))
        XCTAssertEqual(log.remindedUntil, day("2027-01-06"))
    }

    func testTurnedOnLateInTheEveningItIsGivenOnce() {
        let late = moment("2027-01-05 20:00")
        var log = ReminderLog()
        let plan = reminders(now: "2027-01-05 20:00")
        XCTAssertEqual(plan.first?.day.date, day("2027-01-06"))
        log.plan(plan, now: late)
        log.settle(now: late)
        XCTAssertEqual(log.remindedUntil, day("2027-01-06"))
    }

    private func reminders(now: String) -> [Reminder] {
        calendar.reminders(now: moment(now), time: evening, remindedUntil: nil, limit: 60)
    }

    @MainActor
    func testSettingsKeepTheLog() {
        let settings = Settings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        XCTAssertEqual(settings.reminder, ReminderConfig(enabled: false, time: evening))
        XCTAssertNil(settings.language)
        let log = ReminderLog(
            remindedUntil: day("2027-01-06"), planned: [day("2027-01-07"): moment("2027-01-06 19:00")]
        )
        settings.reminderLog = log
        XCTAssertEqual(settings.reminderLog, log)
    }

    // MARK: The notification itself

    func testSaysTheDateAndTheContainer() {
        let reminder = Reminder(at: moment("2027-01-05 19:00"), day: calendar.days[0])
        let now = moment("2027-01-02 10:00")
        let ro = Reminders.pickup(reminder, texts: Texts(.ro), now: now).content
        XCTAssertEqual(ro.title, "Plastic și metal")
        XCTAssertEqual(ro.body, "Miercuri, 6 ianuarie · sac galben")
        let hu = Reminders.pickup(reminder, texts: Texts(.hu), now: now).content
        XCTAssertEqual(hu.title, "Műanyag és fém")
        XCTAssertEqual(hu.body, "Szerda, január 6. · sárga zsák")
    }

    func testLastKnownPickupSaysTheNextYearIsMissing() {
        let reminder = Reminder(at: moment("2027-12-29 19:00"), day: calendar.days.last!)
        let content = Reminders.noData(reminder, texts: Texts(.hu), now: moment("2027-12-01 10:00")).content
        XCTAssertEqual(content.title, "A 2028-es naptár még nincs meg")
    }

    /// Asks iOS itself when it would ring, in winter and in summer time.
    func testRingsByTheClockInSantandrei() throws {
        let today = Day(at: .now)
        for offset in [10, 100, 190, 280] {
            let pickup = PickupDay(date: today.adding(days: offset), types: [.glass])
            let reminder = Reminder(at: pickup.date.adding(days: -1).at(evening), day: pickup)
            let request = Reminders.pickup(reminder, texts: Texts(.ro), now: .now)
            let trigger = try XCTUnwrap(request.trigger as? UNCalendarNotificationTrigger)
            XCTAssertEqual(trigger.nextTriggerDate(), reminder.at)
        }
    }

    func testSampleIsTimedLikeARealOneButToTheSecond() throws {
        let now = moment("2027-01-02 10:00"), at = Date(timeIntervalSince1970: Date.now.timeIntervalSince1970.rounded() + 75)
        let request = Reminders.sample(0, Reminder(at: at, day: calendar.days[0]), texts: Texts(.hu), now: now)
        XCTAssertEqual(request.content.title, "Próba: Műanyag és fém")
        XCTAssertEqual(request.content.body, "Szerda, január 6. · sárga zsák")
        XCTAssertEqual((request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate(), at)
        XCTAssertEqual(
            Reminders.sampleTimes(now: moment("2027-01-02 19:30")),
            [moment("2027-01-02 19:30").addingTimeInterval(10)]
                + ["20:00", "21:00", "22:00"].map { moment("2027-01-02 " + $0) }
        )
        // With the one about the missing calendar, even on a day full of samples. iOS keeps 64.
        XCTAssertLessThanOrEqual(
            Reminders.limit + 1 + Reminders.sampleTimes(now: moment("2027-01-02 00:00")).count, 64
        )
        XCTAssertEqual(Texts(.hu).time(moment("2027-07-05 19:05")), "19:05")
    }

    func testOverdueReminderIsShownAtOnce() {
        let reminder = Reminder(at: moment("2027-01-05 19:00"), day: calendar.days[0])
        XCTAssertNil(Reminders.pickup(reminder, texts: Texts(.ro), now: moment("2027-01-05 20:00")).trigger)
    }
}
