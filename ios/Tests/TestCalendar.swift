import Foundation
@testable import GunoiSantandrei

/// The real file the app ships and downloads.
let naptarJson = CalendarStore.bundledText

func day(_ text: String) -> Day { Day(text)! }

/// A moment by the clocks in Sântandrei, "2027-01-05 19:10".
func moment(_ text: String) -> Date {
    let parts = text.split(separator: " ")
    let clock = parts[1].split(separator: ":").map { Int($0)! }
    return day(String(parts[0])).at(ClockTime(hour: clock[0], minute: clock[1]))
}

extension String {
    func replacing(pattern: String, with text: String) -> String {
        replacingOccurrences(of: pattern, with: text, options: .regularExpression)
    }
}
