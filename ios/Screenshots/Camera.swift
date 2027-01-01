import XCTest

/// Writes screenshots to the Mac's disk; the folder comes from the workflow as TEST_RUNNER_SHOTS.
@MainActor
enum Camera {
    private static let folder = URL(
        filePath: ProcessInfo.processInfo.environment["SHOTS"] ?? NSTemporaryDirectory() + "shots"
    )

    static func shoot(_ name: String) throws {
        // Lets animations and colors settle.
        Thread.sleep(forTimeInterval: 1.5)
        try write(XCUIScreen.main.screenshot().pngRepresentation, name + ".png")
    }

    /// What was on the screen, for finding out why a test failed.
    static func dump(_ app: XCUIApplication, _ name: String) throws {
        try shoot(name)
        try write(Data(app.debugDescription.utf8), name + ".txt")
    }

    private static func write(_ data: Data, _ name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appending(path: name))
    }
}
