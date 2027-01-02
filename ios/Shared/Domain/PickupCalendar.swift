import Foundation

/// The raw value is the name used in naptar.json.
enum WasteType: String, CaseIterable, Sendable {
    case plastic, paper, glass, textile, residual
}

struct PickupDay: Hashable, Sendable {
    let date: Day
    let types: [WasteType]
}

/// Something outside the yearly calendar, like a green waste campaign. Shown `from`...`until`, both included.
/// `title` and `text` are by language code; the parser guarantees every language of the app.
struct Notice: Hashable, Sendable {
    let from: Day
    let until: Day
    let title: [String: String]
    let text: [String: String]
    let link: String?
}

/// Known pickup days. Only dates from the official calendar are in here, nothing is ever computed:
/// outside `years` the answer is "no data", never a guess.
struct PickupCalendar: Sendable {
    let revision: Int
    /// Official calendar link for each known year.
    let sources: [Int: String]
    let days: [PickupDay]
    private let byDate: [Day: PickupDay]
    private let notices: [Notice]

    /// `sources` must not be empty, the parser guarantees it.
    init(revision: Int, sources: [Int: String], days: [PickupDay], notices: [Notice] = []) {
        self.revision = revision
        self.sources = sources
        self.days = days.sorted { $0.date < $1.date }
        self.notices = notices.sorted { $0.from < $1.from }
        byDate = Dictionary(uniqueKeysWithValues: days.map { ($0.date, $0) })
    }

    var years: Set<Int> { Set(sources.keys) }
    var firstMonth: Month { Month(sources.keys.min()!, 1) }
    var lastMonth: Month { Month(sources.keys.max()!, 12) }

    func hasData(for day: Day) -> Bool { sources[day.year] != nil }

    func types(on day: Day) -> [WasteType] { byDate[day]?.types ?? [] }

    /// Earliest first.
    func notices(on today: Day) -> [Notice] { notices.filter { $0.from <= today && today <= $0.until } }

    /// The next pickup day from `today` on, plus the day right after it (usually Wednesday + Thursday).
    func next(from today: Day) -> [PickupDay] {
        guard let first = days.first(where: { $0.date >= today }) else { return [] }
        return [first, byDate[first.date.adding(days: 1)]].compactMap { $0 }
    }
}
