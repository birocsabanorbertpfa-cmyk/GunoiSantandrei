import XCTest

/// Puts the real widgets on the simulator's home screen and lock screen, the way a person would.
@MainActor
final class WidgetScreenshots: XCTestCase {
    private let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    /// The lock screen editor is a process of its own.
    private let editor = XCUIApplication(bundleIdentifier: "com.apple.PosterBoard")
    private let ours = NSPredicate(format: "label CONTAINS 'Gunoi'")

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
        if testRun?.totalFailureCount != 0 {
            try Camera.dump(phone, "failed-springboard")
            try Camera.dump(editor, "failed-lock-screen-editor")
        }
    }

    func testHomeScreen() throws {
        for page in 0..<2 {
            at(0.5, 0.72).press(forDuration: 2)
            tap(phone.buttons["Edit"])
            tap(phone.buttons["Add Widget"])
            let search = phone.searchFields.firstMatch
            tap(search)
            search.typeText("Gunoi")
            tap(phone.collectionViews.cells.matching(ours).firstMatch)
            wait(2)
            for _ in 0..<page { phone.swipeLeft() }
            wait(1)
            tap(phone.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch)
            wait(2)
        }
        XCUIDevice.shared.press(.home)
        // The first drawing waits for the download.
        wait(10)
        try Camera.shoot("widget-home-screen")

        // The widget on top in the other language: Edit Widget > Română ⇄ Magyar
        let widget = phone.icons.matching(
            NSPredicate(format: "label CONTAINS 'Gunoi' AND value CONTAINS 'Widget'")
        ).firstMatch
        let before = widget.screenshot().pngRepresentation
        widget.press(forDuration: 1.5)
        tap(phone.buttons["Edit Widget"])
        let language = phone.switches.firstMatch
        XCTAssertTrue(language.waitForExistence(timeout: 20))
        language.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        wait(1)
        try Camera.shoot("widget-options")
        at(0.5, 0.95).tap()
        wait(10)
        try Camera.shoot("widget-home-screen-hu")
        // Its text cannot be read from outside, but it must have changed.
        XCTAssertNotEqual(widget.screenshot().pngRepresentation, before)
    }

    /// The easy way that the settings screen describes.
    func testIconBecomesWidget() throws {
        let icon = phone.icons.matching(
            NSPredicate(format: "label CONTAINS 'Gunoi' AND NOT (value CONTAINS 'Widget')")
        ).firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 20))
        icon.press(forDuration: 1.5)
        wait(2)
        try Camera.shoot("widget-from-icon-menu")
        try Camera.dump(phone, "widget-from-icon-menu")
        let size = phone.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'medium'")).firstMatch
        if size.waitForExistence(timeout: 3) { size.tap() }
        wait(8)
        try Camera.shoot("widget-from-icon")
        XCUIDevice.shared.press(.home)
    }

    func testLockScreen() throws {
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
        wait(2)
        XCUIDevice.shared.press(.home)
        wait(2)
        at(0.5, 0.5).press(forDuration: 2)
        tap(phone.buttons["Customize"])

        tap(editor.buttons["grouped-widgets-reticle-view"].firstMatch)
        tap(editor.cells.matching(ours).firstMatch)
        for shape in ["Circular", "Rectangular"] {
            tap(editor.buttons.matching(NSPredicate(format: "value CONTAINS %@", shape)).firstMatch)
            wait(2)
        }
        tap(editor.buttons["close"].firstMatch)
        wait(2)
        dragSheetDown()

        // The line above the clock
        at(0.5, 0.093).tap()
        tap(editor.cells.matching(ours).firstMatch)
        wait(2)
        dragSheetDown()
        tap(editor.buttons["editing-done"].firstMatch)
        wait(4)
        at(0.5, 0.5).tap()
        wait(3)
        try Camera.shoot("widget-lock-screen")
    }

    private func at(_ x: Double, _ y: Double) -> XCUICoordinate {
        phone.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    private func dragSheetDown() {
        at(0.5, 0.45).press(forDuration: 0.1, thenDragTo: at(0.5, 0.98))
        wait(2)
    }

    private func wait(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }

    private func tap(_ element: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 20), "line \(line): \(element)", line: line)
        element.tap()
    }
}
