import XCTest

@MainActor
final class AppScreenshots: XCTestCase {
    private let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        if testRun?.totalFailureCount != 0 {
            try Camera.dump(XCUIApplication(), "failed-app")
            try Camera.dump(phone, "failed-springboard")
        }
    }

    private func launch(
        _ language: String, now: String = "2027-01-02T10:00:00Z", _ more: [String] = [], notices: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-language", language] + more
        app.launchEnvironment["GUNOI_NOW"] = now
        app.launchEnvironment["GUNOI_NOTICES"] = notices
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
            app.swipeUp()
            try Camera.shoot("settings-end-\(language)")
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

    func testNotice() throws {
        let notice = """
        [{ "from": "2027-01-02", "until": "2027-01-15",
           "title": { "ro": "Exemplu: deșeuri vegetale", "hu": "Példa: zöldhulladék-gyűjtés" },
           "text": { "ro": "Ce zi vine pe strada ta găsești în listă.",
                     "hu": "Hogy a te utcádba melyik nap mennek, a listában találod." },
           "link": "https://example.org/" }]
        """
        for (language, title, details) in [
            ("ro", "Exemplu: deșeuri vegetale", "Detalii"), ("hu", "Példa: zöldhulladék-gyűjtés", "Részletek"),
        ] {
            let app = launch(language, notices: notice)
            expect(app.staticTexts[title], 20)
            XCTAssertTrue(app.descendants(matching: .any)[details].exists)
            try Camera.shoot("notice-\(language)")
        }
    }

    func testEndOfTheKnownCalendar() throws {
        let app = launch("hu", now: "2027-12-31T10:00:00Z")
        expect(app.staticTexts["A 2028-es naptár még nincs meg"], 20)
        app.buttons["Következő hónap"].tap()
        expect(app.staticTexts["2028. január"], 5)
        XCTAssertFalse(app.buttons["Következő hónap"].isEnabled)
        try Camera.shoot("no-data-hu")
    }

    /// iOS asks only once, so one run allows and the other refuses; the workflow says which.
    /// The app believes it is the evening before the last known pickup, so both notifications are due at once.
    func testNotification() throws {
        let app = launch("hu", now: "2027-12-29T18:00:00Z")
        openSettings(app)
        let reminder = app.switches.firstMatch
        expect(reminder, 10)
        XCTAssertEqual(reminder.value as? String, "0")
        turn(reminder)
        let answers = phone.alerts.buttons
        expect(answers["Allow"], 10)

        if ProcessInfo.processInfo.environment["NOTIFICATIONS"] == "refuse" {
            try Camera.shoot("notification-permission")
            answers.matching(NSPredicate(format: "label BEGINSWITH 'Don'")).firstMatch.tap()
            expect(app.buttons["Telefon beállításai"], 5)
            XCTAssertEqual(reminder.value as? String, "0")
            try Camera.shoot("notification-refused-hu")
        } else {
            answers["Allow"].tap()
            for text in ["Csütörtök, december 30. · fekete kuka", "A 2028-es naptár még nincs meg"] {
                expect(phone.descendants(matching: .any).matching(
                    NSPredicate(format: "label CONTAINS %@", text)
                ).firstMatch, 15)
            }
            try Camera.shoot("notification-hu")
            expect(app.datePickers.firstMatch, 5)
            XCTAssertEqual(reminder.value as? String, "1")
            try Camera.shoot("settings-reminder-on-hu")
        }
    }

    /// The real way through: iOS holds the sample and shows it by itself while the app is in the background.
    /// Runs after testNotification, which has switched the reminder on.
    func testSampleNotification() throws {
        if ProcessInfo.processInfo.environment["NOTIFICATIONS"] == "refuse" { throw XCTSkip("refused") }
        // Forgets that testNotification has already announced the last pickup.
        let app = launch("hu", ["-reminded_until", ""])
        openSettings(app)
        let send = app.buttons["Próbaértesítések"]
        expect(send, 10)
        send.tap()
        expect(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Az igazi legközelebb'")).firstMatch, 5)
        try Camera.shoot("reminder-sample-hu")
        XCUIDevice.shared.press(.home)
        expect(phone.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Próba: '")
        ).firstMatch, 20)
        try Camera.shoot("reminder-sample-arrived-hu")
    }

    private func expect(_ element: XCUIElement, _ seconds: TimeInterval, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: seconds), "line \(line): \(element)", line: line)
    }

    /// A tap in the middle of the row does not reach the switch itself.
    private func turn(_ toggle: XCUIElement) {
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
    }
}
