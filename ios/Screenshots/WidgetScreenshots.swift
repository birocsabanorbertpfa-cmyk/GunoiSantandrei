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
        try Camera.dump(phone, "lock-1")
        phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 2)
        Thread.sleep(forTimeInterval: 2)
        try Camera.dump(phone, "lock-2")
        tap(phone.buttons["Customize"])
        let editor = XCUIApplication(bundleIdentifier: "com.apple.PosterBoard")
        Thread.sleep(forTimeInterval: 8)
        try Camera.dump(editor, "lock-3")
        let add = editor.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS[c] 'widget'")
        ).firstMatch
        if add.exists { add.tap() } else {
            phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28)).tap()
        }
        Thread.sleep(forTimeInterval: 5)
        try Camera.dump(editor, "lock-4")
        try Camera.dump(phone, "lock-4-springboard")
    }

    private func tap(_ element: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "line \(line): \(element)", line: line)
        element.tap()
    }
}
