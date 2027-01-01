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

    static func write(_ data: Data, _ name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appending(path: name))
    }
}
