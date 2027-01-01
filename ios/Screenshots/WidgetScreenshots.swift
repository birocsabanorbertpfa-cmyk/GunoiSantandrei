import XCTest

/// Puts the real widgets on the simulator's home screen, the way a person would.
@MainActor
final class WidgetScreenshots: XCTestCase {
    private let phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        try? Camera.shoot("widget-last-state")
        try? Camera.write(Data(phone.debugDescription.utf8), "widget-last-state.txt")
        XCUIDevice.shared.appearance = .light
    }

    func testHomeScreenWidgets() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons.firstMatch.waitForExistence(timeout: 20))
        XCUIDevice.shared.press(.home)

        for page in 0..<2 { try addWidget(page: page) }
        XCUIDevice.shared.press(.home)
        // The first drawing waits for the download.
        Thread.sleep(forTimeInterval: 20)
        try Camera.shoot("widget-light")
        XCUIDevice.shared.appearance = .dark
        Thread.sleep(forTimeInterval: 3)
        try Camera.shoot("widget-dark")
    }

    private func addWidget(page: Int) throws {
        phone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2)
        tap(phone.buttons["Edit"])
        tap(phone.buttons["Add Widget"])
        let search = phone.searchFields.firstMatch
        tap(search)
        search.typeText("Gunoi")
        tap(phone.collectionViews.cells.matching(NSPredicate(format: "label CONTAINS 'Gunoi'")).firstMatch)
        Thread.sleep(forTimeInterval: 2)
        for _ in 0..<page { phone.swipeLeft() }
        try Camera.shoot("widget-gallery-\(page)")
        tap(phone.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch)
        Thread.sleep(forTimeInterval: 2)
    }

    private func tap(_ element: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element)", line: line)
        element.tap()
    }
}
