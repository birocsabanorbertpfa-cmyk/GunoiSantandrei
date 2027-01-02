import XCTest

@MainActor
final class AppScreenshots: XCTestCase {
    private let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let preferences = XCUIApplication(bundleIdentifier: "com.apple.Preferences")

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        if testRun?.totalFailureCount != 0 {
            try Camera.dump(XCUIApplication(), "failed-app")
            try Camera.dump(preferences, "failed-phone-settings")
            try Camera.dump(phone, "failed-springboard")
        }
    }

    private func launch(_ language: String, now: String = "2027-01-02T10:00:00Z") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-language", language]
        app.launchEnvironment["GUNOI_NOW"] = now
        app.launch()
        return app
    }

    private func openSettings(_ app: XCUIApplication) {
        app.navigationBars.buttons.matching(NSPredicate(format: "label IN {'Setări', 'Beállítások'}")).firstMatch.tap()
    }

    func testScreens() throws {
        for language in ["ro", "hu"] {
            let app = launch(language)
            expect(app.buttons["2027-01-06"], 20)
            try Camera.shoot("home-\(language)")
            openSettings(app)
            expect(app.switches.firstMatch, 10)
            try Camera.shoot("settings-\(language)")
        }
    }

    func testCalendarTurnsAndTellsTheDay() throws {
        let app = launch("hu")
        let next = app.buttons["Következő hónap"]
        expect(next, 20)
        XCTAssertFalse(app.buttons["Előző hónap"].isEnabled)

        app.buttons["2027-01-13"].tap()
        XCTAssertTrue(app.staticTexts["2027. január"].exists)
        XCTAssertTrue(app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Szerda, január 13.' AND label CONTAINS 'Papír és karton, kék zsák'")
        ).firstMatch.exists)
        try Camera.shoot("day-hu")

        let right = app.buttons["2027-01-17"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let left = app.buttons["2027-01-11"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        right.press(forDuration: 0.05, thenDragTo: left)
        expect(app.staticTexts["2027. február"], 5)
        next.tap(); next.tap(); next.tap()
        expect(app.staticTexts["2027. május"], 5)
        try Camera.shoot("month-of-six-weeks-hu")
    }

    func testEndOfTheKnownCalendar() throws {
        let app = launch("hu", now: "2027-12-31T10:00:00Z")
        expect(app.staticTexts["A 2028-es naptár még nincs meg"], 20)
        app.buttons["Következő hónap"].tap()
        expect(app.staticTexts["2028. január"], 5)
        XCTAssertFalse(app.buttons["Következő hónap"].isEnabled)
        try Camera.shoot("no-data-hu")
    }

    /// Refuses first, then allows in the phone's settings, the way the app offers it. The app believes it
    /// is the evening before the last known pickup, so both notifications are due at once.
    func testNotification() throws {
        let app = launch("hu", now: "2027-12-29T18:00:00Z")
        openSettings(app)
        let reminder = app.switches.firstMatch
        expect(reminder, 10)
        XCTAssertEqual(reminder.value as? String, "0")

        turn(reminder)
        let refuse = phone.alerts.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Don'")).firstMatch
        expect(refuse, 10)
        try Camera.shoot("notification-permission")
        refuse.tap()
        let wayOut = app.buttons["Telefon beállításai"]
        expect(wayOut, 5)
        XCTAssertEqual(reminder.value as? String, "0")
        try Camera.shoot("notification-refused-hu")

        let allow = preferences.switches.firstMatch
        wayOut.tap()
        if !allow.waitForExistence(timeout: 20) {
            // Settings that were not running yet may open on their first page in the simulator.
            try Camera.dump(preferences, "phone-settings-first-try")
            app.activate()
            expect(wayOut, 10)
            wayOut.tap()
        }
        expect(allow, 20)
        turn(allow)
        try Camera.shoot("notification-phone-settings")

        app.activate()
        XCTAssertTrue(wayOut.waitForNonExistence(timeout: 10))
        turn(reminder)
        let shown = phone.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Csütörtök, december 30. · fekete kuka'")
        ).firstMatch
        expect(shown, 10)
        try Camera.shoot("notification-hu")
        expect(app.datePickers.firstMatch, 5)
        XCTAssertEqual(reminder.value as? String, "1")
    }

    private func expect(_ element: XCUIElement, _ seconds: TimeInterval, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: seconds), "line \(line): \(element)", line: line)
    }

    /// A tap in the middle of the row does not reach the switch itself.
    private func turn(_ toggle: XCUIElement) {
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
    }
}
