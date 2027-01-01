import XCTest
@testable import GunoiSantandrei

@MainActor
final class CalendarStoreTests: XCTestCase {
    private let saved = URL.temporaryDirectory.appending(path: "\(UUID().uuidString)/naptar.json")

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: saved.deletingLastPathComponent())
    }

    private func store(bundled: String = naptarJson) -> CalendarStore {
        CalendarStore(saved: saved, bundled: bundled)
    }

    private func revision(_ n: Int, _ text: String = naptarJson) -> String {
        text.replacing(pattern: "\"revision\": \\d+", with: "\"revision\": \(n)")
    }

    /// Plastic moves from Wednesday 6 to Friday 8 January.
    private var moved: String {
        revision(1000, naptarJson.replacingOccurrences(of: "2027-01-06", with: "2027-01-08"))
    }

    func testStartsWithTheBundledCalendar() {
        XCTAssertEqual(store().calendar.types(on: day("2027-01-06")), [.plastic])
    }

    func testTakesANewerCalendarAndKeepsItAfterRestart() {
        let first = store()
        XCTAssertTrue(first.offer(moved))
        for store in [first, store()] {
            XCTAssertEqual(store.calendar.types(on: day("2027-01-06")), [])
            XCTAssertEqual(store.calendar.types(on: day("2027-01-08")), [.plastic])
        }
    }

    func testNewerAppVersionBeatsAnOldDownload() {
        store().offer(moved)
        XCTAssertEqual(store(bundled: revision(1001)).calendar.revision, 1001)
    }

    func testAddsTheNextYear() throws {
        // All 2027 dates are valid in 2028 too.
        var file = try JSONSerialization.jsonObject(with: Data(moved.utf8)) as! [String: Any]
        var years = file["years"] as! [String: Any]
        let text = String(data: try JSONSerialization.data(withJSONObject: years["2027"]!), encoding: .utf8)!
            .replacingOccurrences(of: "2027-", with: "2028-")
        years["2028"] = try JSONSerialization.jsonObject(with: Data(text.utf8))
        file["years"] = years
        let both = String(data: try JSONSerialization.data(withJSONObject: file), encoding: .utf8)!

        let store = store()
        XCTAssertTrue(store.offer(both))
        XCTAssertEqual(store.calendar.years, [2027, 2028])
    }

    func testRefusesBrokenFiles() {
        let store = store()
        let broken = [
            "",
            "404: Not Found",
            "<html></html>",
            "{}",
            String(moved.dropLast(40)),
            moved.replacingOccurrences(of: "\"format\": 1", with: "\"format\": 2"),
            moved.replacingOccurrences(of: "\"2027-02-03\"", with: "\"2027-02-30\""),
            moved.replacingOccurrences(of: "\"2027-02-03\"", with: "\"2028-02-03\""),
            moved.replacingOccurrences(of: "\"2027-02-03\"", with: "\"2027-02-17\""),
            moved.replacingOccurrences(of: "\"glass\"", with: "\"glas\""),
            moved.replacingOccurrences(of: "https://", with: "http://"),
            // No residual waste in December.
            moved.replacing(pattern: "\"2027-12-(02|09|16|23)\",? *", with: "")
                .replacing(pattern: ",\\s*\"2027-12-30\"", with: ""),
            // 2027 would disappear.
            moved.replacingOccurrences(of: "\"2027\"", with: "\"2028\"").replacingOccurrences(of: "2027-", with: "2028-"),
        ]
        for text in broken {
            XCTAssertNotEqual(text, moved)
            XCTAssertFalse(store.offer(text), "accepted: \(text.prefix(60))")
        }
        XCTAssertEqual(store.calendar.types(on: day("2027-01-06")), [.plastic])
        XCTAssertFalse(FileManager.default.fileExists(atPath: saved.path))
    }

    func testRefusesAnOlderRevision() {
        let store = store()
        store.offer(moved)
        XCTAssertFalse(store.offer(revision(999)))
    }

    func testDamagedSavedFileFallsBackToTheBundledOne() throws {
        try FileManager.default.createDirectory(at: saved.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{ broken".utf8).write(to: saved)
        XCTAssertEqual(store().calendar.types(on: day("2027-01-06")), [.plastic])
    }

    // MARK: Daily download

    private func download(
        into store: CalendarStore, defaults: UserDefaults, status: Int, _ text: String
    ) -> CalendarDownload {
        CalendarDownload(store: store, defaults: defaults) { url in
            (Data(text.utf8), HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!)
        }
    }

    private func freshDefaults() -> UserDefaults { UserDefaults(suiteName: UUID().uuidString)! }

    func testDownloadsOnceADay() async {
        let store = store()
        let defaults = freshDefaults()
        let start = moment("2027-01-02 10:00")
        await download(into: store, defaults: defaults, status: 200, moved).runIfDue(now: start)
        XCTAssertEqual(store.calendar.revision, 1000)

        let newer = download(into: store, defaults: defaults, status: 200, revision(1001))
        await newer.runIfDue(now: start.addingTimeInterval(60 * 60))
        XCTAssertEqual(store.calendar.revision, 1000)
        await newer.runIfDue(now: start.addingTimeInterval(24 * 60 * 60))
        XCTAssertEqual(store.calendar.revision, 1001)
    }

    func testErrorPageIsNotTaken() async {
        let store = store()
        let before = store.calendar.revision
        await download(into: store, defaults: freshDefaults(), status: 404, moved).runIfDue(now: .now)
        XCTAssertEqual(store.calendar.revision, before)
    }

    func testWithoutNetworkItTriesAgain() async {
        let store = store()
        let defaults = freshDefaults()
        await CalendarDownload(store: store, defaults: defaults) { _ in throw URLError(.notConnectedToInternet) }
            .runIfDue(now: .now)
        await download(into: store, defaults: defaults, status: 200, moved).runIfDue(now: .now)
        XCTAssertEqual(store.calendar.revision, 1000)
    }
}
