import XCTest

/// Puts the real widgets on the simulator's home screen and lock screen, the way a person would.
@MainActor
final class WidgetScreenshots: XCTestCase {
    private let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() async throws {
        continueAfterFailure = false
        // iOS offers the widgets of an app only after its first start.
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons.firstMatch.waitForExistence(timeout: 20))
        XCUIDevice.shared.press(.home)
        try await Task.sleep(for: .seconds(1))
    }

    override func tearDown() async throws {
        try Camera.dump(phone, "widget-last-state")
    }

    func testHomeScreen() throws {
        for page in 0..<2 {
            phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2)
            tap(phone.buttons["Edit"])
            tap(phone.buttons["Add Widget"])
            let search = phone.searchFields.firstMatch
            tap(search)
            search.typeText("Gunoi")
            tap(phone.collectionViews.cells.matching(NSPredicate(format: "label CONTAINS 'Gunoi'")).firstMatch)
            Thread.sleep(forTimeInterval: 2)
            for _ in 0..<page { phone.swipeLeft() }
            Thread.sleep(forTimeInterval: 1)
            tap(phone.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch)
            Thread.sleep(forTimeInterval: 2)
        }
        XCUIDevice.shared.press(.home)
        // The first drawing waits for the download.
        Thread.sleep(forTimeInterval: 10)
        try Camera.shoot("widget-home-screen")
    }

    func testLockScreen() throws {
        let lock = NSSelectorFromString("pressLockButton")
        XCUIDevice.shared.perform(lock)
        Thread.sleep(forTimeInterval: 2)
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 2)
        tap(phone.buttons["Customize"])

        // The editor is a process of its own.
        let editor = XCUIApplication(bundleIdentifier: "com.apple.PosterBoard")
        let ours = NSPredicate(format: "label CONTAINS 'Gunoi'")
        tap(editor.buttons["grouped-widgets-reticle-view"].firstMatch)
        tap(editor.cells.matching(ours).firstMatch)
        for shape in ["Circular", "Rectangular"] {
            tap(editor.buttons.matching(NSPredicate(format: "value CONTAINS %@", shape)).firstMatch)
            Thread.sleep(forTimeInterval: 2)
        }
        try Camera.dump(editor, "lock-1")
        tap(editor.buttons["close"].firstMatch)
        Thread.sleep(forTimeInterval: 2)
        try Camera.dump(editor, "lock-2")
        // Lets go of the sheet, then opens the one for the line above the clock.
        drag(from: 0.45, to: 0.98)
        phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.093)).tap()
        tap(editor.cells.matching(ours).firstMatch)
        Thread.sleep(forTimeInterval: 2)
        try Camera.dump(editor, "lock-3")
        drag(from: 0.44, to: 0.98)
        Thread.sleep(forTimeInterval: 2)
        try Camera.dump(editor, "lock-4")
        tap(editor.buttons["editing-done"].firstMatch)
        Thread.sleep(forTimeInterval: 4)
        try Camera.dump(phone, "lock-5")
    }

    private func drag(from: Double, to: Double) {
        phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
            .press(forDuration: 0.1, thenDragTo: phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)))
    }

    private func tap(_ element: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "line \(line): \(element)", line: line)
        element.tap()
    }
}
