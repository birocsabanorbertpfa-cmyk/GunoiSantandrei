import XCTest

@MainActor
final class AppScreenshots: XCTestCase {
    private let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        XCUIDevice.shared.appearance = .light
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
            for (appearance, suffix) in [(XCUIDevice.Appearance.light, "light"), (.dark, "dark")] {
                XCUIDevice.shared.appearance = appearance
                let app = launch(language)
                XCTAssertTrue(app.buttons["2027-01-06"].waitForExistence(timeout: 20))
                try Camera.shoot("home-\(language)-\(suffix)")
                openSettings(app)
                XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 10))
                try Camera.shoot("settings-\(language)-\(suffix)")
            }
        }
    }

    func testCalendarTurnsAndTellsTheDay() throws {
        let app = launch("hu")
        let next = app.buttons["Következő hónap"]
        XCTAssertTrue(next.waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Előző hónap"].isEnabled)

        app.buttons["2027-01-13"].tap()
        XCTAssertTrue(app.staticTexts["2027. január"].exists)
        XCTAssertTrue(app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Szerda, január 13.' AND label CONTAINS 'Papír és karton, kék zsák'")
        ).firstMatch.exists)
        try Camera.shoot("day-hu-light")

        app.buttons["2027-01-14"].swipeLeft()
        XCTAssertTrue(app.staticTexts["2027. február"].waitForExistence(timeout: 5))
        next.tap(); next.tap(); next.tap()
        XCTAssertTrue(app.staticTexts["2027. május"].waitForExistence(timeout: 5))
        try Camera.shoot("month-of-six-weeks-hu-light")
    }

    func testEndOfTheKnownCalendar() throws {
        let app = launch("hu", now: "2027-12-31T10:00:00Z")
        XCTAssertTrue(app.staticTexts["A 2028-es naptár még nincs meg"].waitForExistence(timeout: 20))
        app.buttons["Következő hónap"].tap()
        XCTAssertTrue(app.staticTexts["2028. január"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Következő hónap"].isEnabled)
        try Camera.shoot("no-data-hu-light")
    }

    /// Refuses first, then allows in the phone's settings, the way the app offers it. The app believes it
    /// is the evening before the last known pickup, so both notifications are due at once.
    func testNotification() throws {
        let app = launch("hu", now: "2027-12-29T18:00:00Z")
        openSettings(app)
        let reminder = app.switches.firstMatch
        XCTAssertTrue(reminder.waitForExistence(timeout: 10))
        XCTAssertEqual(reminder.value as? String, "0")

        turn(reminder)
        let refuse = phone.alerts.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Don'")).firstMatch
        XCTAssertTrue(refuse.waitForExistence(timeout: 10))
        try Camera.shoot("notification-permission")
        refuse.tap()
        let wayOut = app.buttons["Telefon beállításai"]
        XCTAssertTrue(wayOut.waitForExistence(timeout: 5))
        XCTAssertEqual(reminder.value as? String, "0")
        try Camera.shoot("notification-refused-hu")

        wayOut.tap()
        let preferences = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        let allow = preferences.switches.firstMatch
        XCTAssertTrue(allow.waitForExistence(timeout: 20))
        turn(allow)
        try Camera.shoot("notification-phone-settings")

        app.activate()
        XCTAssertTrue(wayOut.waitForNonExistence(timeout: 10))
        turn(reminder)
        let shown = phone.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Csütörtök, december 30. · fekete kuka'")
        ).firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 10))
        try Camera.shoot("notification-hu")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(reminder.value as? String, "1")
    }

    /// A tap in the middle of the row does not reach the switch itself.
    private func turn(_ toggle: XCUIElement) {
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
    }
}
