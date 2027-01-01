import Foundation

private struct CalendarFile: Decodable {
    let format: Int
    let revision: Int
    let years: [String: YearFile]
}

private struct YearFile: Decodable {
    let source: String
    let pickups: [String: [String]]
}

struct CalendarError: Error, CustomStringConvertible {
    let description: String
}

/// Reads naptar.json. A broken or incomplete file throws, so a wrong upload can never replace a good calendar.
/// The rules are the same as in the Android app's CalendarParser.kt.
func parseCalendar(_ text: String) throws -> PickupCalendar {
    let file = try JSONDecoder().decode(CalendarFile.self, from: Data(text.utf8))
    try require(file.format == 1, "unsupported format \(file.format)")
    try require(!file.years.isEmpty, "no years")

    var sources: [Int: String] = [:]
    var days: [PickupDay] = []
    for (key, data) in file.years {
        guard let year = Int(key) else { throw CalendarError(description: "bad year \(key)") }
        try require(sources[year] == nil, "\(year): repeated year")
        sources[year] = data.source
        days += try parseYear(year, data)
    }
    return PickupCalendar(revision: file.revision, sources: sources, days: days)
}

private func parseYear(_ year: Int, _ data: YearFile) throws -> [PickupDay] {
    try require(data.source.hasPrefix("https://"), "\(year): bad source link")
    try require(
        Set(data.pickups.keys) == Set(WasteType.allCases.map(\.rawValue)),
        "\(year): waste types are \(data.pickups.keys)"
    )

    var types: [Day: [WasteType]] = [:]
    for type in WasteType.allCases {
        let dates = try data.pickups[type.rawValue]!.map { text in
            guard let day = Day(text) else { throw CalendarError(description: "\(year): bad date \(text)") }
            return day
        }
        try require(!dates.isEmpty, "\(year): no \(type) dates")
        try require(Set(dates).count == dates.count, "\(year): repeated \(type) date")
        try require(dates.allSatisfy { $0.year == year }, "\(year): \(type) date in another year")
        // Residual waste goes weekly, so every month must have some: catches half-finished files.
        if type == .residual {
            let months = Set(dates.map(\.month))
            try require(months.count == 12, "\(year): residual dates only in months \(months.sorted())")
        }
        for date in dates { types[date, default: []].append(type) }
    }
    return types.map { PickupDay(date: $0.key, types: $0.value) }
}

private func require(_ condition: Bool, _ message: @autoclosure () -> String) throws {
    if !condition { throw CalendarError(description: message()) }
}
