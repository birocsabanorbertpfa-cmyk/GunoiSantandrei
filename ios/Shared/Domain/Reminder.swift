import Foundation

/// A notification due `at` the evening before `day`.
struct Reminder: Equatable, Sendable {
    let at: Date
    let day: PickupDay
}

extension PickupCalendar {
    /// The next reminders to give, soonest first; empty when no later pickup is known.
    ///
    /// The first one may already be past: the switch was turned on late in the evening. Then it is due right
    /// away, as long as the pickup day has not begun. `remindedUntil` is the last pickup already announced.
    func reminders(now: Date, time: ClockTime, remindedUntil: Day?, limit: Int) -> [Reminder] {
        let today = Day(at: now)
        return days
            .filter { $0.date > today && (remindedUntil == nil || $0.date > remindedUntil!) }
            .prefix(limit)
            .map { Reminder(at: $0.date.adding(days: -1).at(time), day: $0) }
    }
}

/// What was handed over to iOS. The app does not run when a notification appears, so what has been
/// announced is worked out from this afterwards.
struct ReminderLog: Equatable {
    private(set) var remindedUntil: Day?
    private(set) var planned: [Day: Date] = [:]

    init(remindedUntil: Day? = nil, planned: [Day: Date] = [:]) {
        self.remindedUntil = remindedUntil
        self.planned = planned
    }

    /// Counts everything as announced that was due by `now`, and forgets the rest of the old plan.
    mutating func settle(now: Date) {
        let given = planned.filter { $0.value <= now }.keys.max()
        remindedUntil = [remindedUntil, given].compactMap { $0 }.max()
        planned = [:]
    }

    /// An overdue reminder goes out at once, so it counts as given `now`.
    mutating func plan(_ reminders: [Reminder], now: Date) {
        planned = Dictionary(uniqueKeysWithValues: reminders.map { ($0.day.date, max($0.at, now)) })
    }
}
