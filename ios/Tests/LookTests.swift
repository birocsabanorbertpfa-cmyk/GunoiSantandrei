import SwiftUI
import XCTest
@testable import GunoiSantandrei

final class TextsTests: XCTestCase {
    func testBothLanguagesHaveEveryText() {
        for language in Language.allCases {
            let texts = Texts(language)
            for key in Texts.Key.allCases {
                XCTAssertNotEqual(texts[key], key.rawValue, "\(language): \(key)")
            }
        }
    }

    func testAutomaticLanguage() {
        XCTAssertEqual(Language.preferred(from: ["hu-RO", "ro-RO"]), .hu)
        XCTAssertEqual(Language.preferred(from: ["ro-RO", "hu-RO"]), .ro)
        XCTAssertEqual(Language.preferred(from: ["en-US", "hu-HU"]), .hu)
        XCTAssertEqual(Language.preferred(from: ["en-US", "de-DE"]), .ro)
        XCTAssertEqual(Language.preferred(from: []), .ro)
    }

    func testDates() {
        let ro = Texts(.ro), hu = Texts(.hu), date = day("2027-01-06")
        XCTAssertEqual(ro.date(date), "Miercuri, 6 ianuarie")
        XCTAssertEqual(hu.date(date), "Szerda, január 6.")
        XCTAssertEqual(ro.month(Month(2027, 1)), "Ianuarie 2027")
        XCTAssertEqual(hu.month(Month(2027, 1)), "2027. január")
        XCTAssertEqual(hu.shortDate(date), "Sze, jan. 6.")
        XCTAssertEqual(ro.shortDate(date), "Mie., 6 ian.")
        XCTAssertEqual(hu.shortestDate(date), "Jan. 6.")
        XCTAssertEqual(ro.shortestDate(date), "6 ian.")
        XCTAssertEqual(ro.weekdays.count, 7)
        XCTAssertEqual(hu.weekdays, ["H", "K", "Sze", "Cs", "P", "Szo", "V"])
        XCTAssertEqual(hu(.inDays, 4), "4 nap múlva")
    }
}

/// Every text must be readable on its background in light and dark mode (WCAG AA, 4.5:1).
final class ContrastTests: XCTestCase {
    private func luminance(_ name: String, _ style: UIUserInterfaceStyle) throws -> Double {
        let color = try XCTUnwrap(UIColor(named: name), name)
            .resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var (r, g, b): (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        color.getRed(&r, green: &g, blue: &b, alpha: nil)
        let linear = [r, g, b].map { c in c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }

    func testContrast() throws {
        let waste = WasteType.allCases.map(\.rawValue.capitalized).map { ("onWaste" + $0, "waste" + $0) }
        let pairs = waste + [
            ("text", "background"), ("text", "surface"), ("textSoft", "background"), ("textSoft", "surface"),
            ("accent", "background"), ("accent", "surface"), ("accent", "hero"),
            ("onAccent", "accent"), ("onHero", "hero"), ("onNotice", "notice"),
            // The selected day is drawn on the line color.
            ("text", "line"),
        ]
        for style in [UIUserInterfaceStyle.light, .dark] {
            for (text, back) in pairs {
                let pair = [try luminance(text, style), try luminance(back, style)].sorted()
                let ratio = (pair[1] + 0.05) / (pair[0] + 0.05)
                XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(text) on \(back), style \(style.rawValue)")
            }
        }
    }

    func testEveryWasteTypeHasAnIcon() {
        for type in WasteType.allCases { XCTAssertNotNil(UIImage(named: type.rawValue), type.rawValue) }
        XCTAssertNotNil(UIImage(named: "notice"))
    }
}
