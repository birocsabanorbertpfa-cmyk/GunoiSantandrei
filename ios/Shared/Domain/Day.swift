import Foundation

/// Pickups happen in Sântandrei, so "today" is always the local day there, wherever the phone is.
let santandrei: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Bucharest")!
    return calendar
}()

/// Day arithmetic happens in UTC, where no day is longer or shorter than 24 hours.
let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

/// A calendar day without time or time zone.
struct Day: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    /// The day in Sântandrei at the given moment.
    init(at moment: Date) {
        self.init(moment, in: santandrei)
    }

    /// Accepts only "yyyy-MM-dd", and only days that exist.
    init?(_ text: String) {
        guard text.wholeMatch(of: /[0-9]{4}-[0-9]{2}-[0-9]{2}/) != nil else { return nil }
        let parts = text.split(separator: "-").compactMap { Int($0) }
        let parsed = DateComponents(year: parts[0], month: parts[1], day: parts[2])
        guard parsed.isValidDate(in: utc), let date = utc.date(from: parsed) else { return nil }
        self.init(date, in: utc)
    }

    fileprivate init(_ date: Date, in calendar: Calendar) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        year = parts.year!
        month = parts.month!
        day = parts.day!
    }

    /// Midnight UTC, for arithmetic and formatting only.
    var utcDate: Date { utc.date(from: DateComponents(year: year, month: month, day: day))! }

    /// 1 is Monday, 7 is Sunday.
    var weekday: Int { (utc.component(.weekday, from: utcDate) + 5) % 7 + 1 }

    func adding(days: Int) -> Day {
        Day(utc.date(byAdding: .day, value: days, to: utcDate)!, in: utc)
    }

    func days(until other: Day) -> Int {
        utc.dateComponents([.day], from: utcDate, to: other.utcDate).day!
    }

    /// The moment the clocks in Sântandrei show the given time on this day.
    func at(_ time: ClockTime) -> Date {
        santandrei.date(from: components(at: time))!
    }

    func components(at time: ClockTime) -> DateComponents {
        DateComponents(
            calendar: santandrei, timeZone: santandrei.timeZone,
            year: year, month: month, day: day, hour: time.hour, minute: time.minute
        )
    }

    /// "yyyy-MM-dd"
    var iso: String { String(format: "%04d-%02d-%02d", year, month, day) }

    static func < (a: Day, b: Day) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }
}

struct Month: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int

    init(_ year: Int, _ month: Int) {
        self.year = year
        self.month = month
    }

    init(of day: Day) {
        self.init(day.year, day.month)
    }

    var firstDay: Day { Day(utc.date(from: DateComponents(year: year, month: month, day: 1))!, in: utc) }

    func adding(months: Int) -> Month {
        let index = year * 12 + month - 1 + months
        return Month(index / 12, index % 12 + 1)
    }

    func months(until other: Month) -> Int {
        (other.year - year) * 12 + other.month - month
    }

    /// Days of the month in Monday-first weeks; nil pads the days of the neighbouring months.
    var weeks: [[Day?]] {
        let length = firstDay.days(until: adding(months: 1).firstDay)
        var cells: [Day?] = Array(repeating: nil, count: firstDay.weekday - 1)
        cells += (0..<length).map { firstDay.adding(days: $0) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    static func < (a: Month, b: Month) -> Bool {
        (a.year, a.month) < (b.year, b.month)
    }
}

/// A time of day, such as 19:00.
struct ClockTime: Hashable, Sendable {
    var hour: Int
    var minute: Int

    static let midnight = ClockTime(hour: 0, minute: 0)
}
