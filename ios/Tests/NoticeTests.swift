import XCTest
@testable import GunoiSantandrei

/// The same cases as in the Android app's NoticeTest.kt.
final class NoticeTests: XCTestCase {
    private let campaign = """
    {
        "from": "2027-04-01", "until": "2027-04-14",
        "title": { "ro": "Deșeuri vegetale", "hu": "Zöldhulladék" },
        "text": { "ro": "Pe străzi.", "hu": "Utcánként." },
        "link": "https://example.org/lista.pdf"
    }
    """

    private func calendar(_ notices: [String]) throws -> PickupCalendar {
        let rest = naptarJson.drop { $0 != "{" }.dropFirst()
        return try parseCalendar("{ \"notices\": [\(notices.joined(separator: ","))]," + rest)
    }

    private func titles(_ date: String, _ notices: String...) throws -> [String?] {
        try calendar(notices).notices(on: day(date)).map { $0.title["hu"] }
    }

    func testShowsOnlyInItsTime() throws {
        XCTAssertEqual(try titles("2027-03-31", campaign), [])
        XCTAssertEqual(try titles("2027-04-01", campaign), ["Zöldhulladék"])
        XCTAssertEqual(try titles("2027-04-14", campaign), ["Zöldhulladék"])
        XCTAssertEqual(try titles("2027-04-15", campaign), [])
    }

    func testSeveralCanRunTogetherEarliestFirst() throws {
        let earlier = campaign.replacingOccurrences(of: "2027-04-01", with: "2027-03-20")
            .replacingOccurrences(of: "Zöldhulladék", with: "Lomtalanítás")
        XCTAssertEqual(try titles("2027-04-02", campaign, earlier), ["Lomtalanítás", "Zöldhulladék"])
    }

    func testLinkIsOptional() throws {
        let noLink = campaign.replacing(pattern: ",\\s*\"link\".*", with: "")
        XCTAssertNotEqual(noLink, campaign)
        XCTAssertEqual(try titles("2027-04-01", noLink), ["Zöldhulladék"])
    }

    func testRefusesBrokenNotices() {
        for (old, new) in [
            ("2027-04-14", "2027-03-14"),
            ("2027-04-14", "2027-04-31"),
            (", \"hu\": \"Utcánként.\"", ""),
            ("Pe străzi.", " "),
            ("https://", "http://"),
            ("\"until\"", "\"to\""),
        ] {
            let broken = campaign.replacingOccurrences(of: old, with: new)
            XCTAssertNotEqual(broken, campaign)
            XCTAssertThrowsError(try calendar([broken]), "\(old) -> \(new)")
        }
    }
}
