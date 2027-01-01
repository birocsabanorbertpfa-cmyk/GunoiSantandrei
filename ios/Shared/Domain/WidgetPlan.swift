import Foundation

/// What the widget shows from `start` on.
struct WidgetMoment: Equatable, Sendable {
    let start: Date
    let today: Day
    let days: [PickupDay]
}

extension PickupCalendar {
    /// One moment for now and one for each following midnight in Sântandrei, so iOS turns the day by itself.
    func widgetMoments(now: Date, count: Int) -> [WidgetMoment] {
        let today = Day(at: now)
        return (0..<count).map { offset in
            let day = today.adding(days: offset)
            return WidgetMoment(start: offset == 0 ? now : day.at(.midnight), today: day, days: next(from: day))
        }
    }
}
