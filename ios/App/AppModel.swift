import BackgroundTasks
import Foundation
import Observation

/// What the screens show, and the daily chores behind them.
@MainActor
@Observable
final class AppModel {
    let store: CalendarStore
    private(set) var today: Day
    private(set) var texts: Texts
    private(set) var reminder: ReminderConfig
    /// The choice made in the app; nil follows the phone.
    private(set) var language: Language?

    @ObservationIgnored private let settings: Settings
    @ObservationIgnored private let reminders: Reminders
    @ObservationIgnored private let download: CalendarDownload

    init() {
        let store = CalendarStore()
        let settings = Settings()
        self.store = store
        self.settings = settings
        reminders = Reminders(store: store, settings: settings)
        download = CalendarDownload(store: store)
        today = Day(at: Clock.now)
        language = settings.language
        texts = Texts(settings.language ?? .automatic)
        reminder = settings.reminder
    }

    var calendar: PickupCalendar { store.calendar }

    var notices: [Notice] {
        #if DEBUG
        // The screenshots bring their own: GUNOI_NOTICES is the "notices" list of a naptar.json.
        if let list = ProcessInfo.processInfo.environment["GUNOI_NOTICES"] {
            let text: String = "{ \"notices\": \(list)," + CalendarStore.bundledText.drop { $0 != "{" }.dropFirst()
            return (try? parseCalendar(text))?.notices(on: today) ?? []
        }
        #endif
        return calendar.notices(on: today)
    }

    /// Page of the waste company where the calendar of every year appears.
    static let officialPage = URL(string: "https://rervest.ro/utile/zona-metropolitana-oradea/")!

    /// This year's official calendar if we know it.
    var officialCalendar: URL {
        calendar.sources[today.year].flatMap { URL(string: $0) } ?? Self.officialPage
    }

    func choose(_ language: Language?) {
        settings.language = language
        self.language = language
        texts = Texts(language ?? .automatic)
        planReminders()
    }

    func change(_ reminder: ReminderConfig) {
        settings.reminder = reminder
        self.reminder = reminder
        planReminders()
    }

    /// Keeps today's date right while the app stays open over midnight or comes back days later.
    func runWhileActive() async {
        planReminders()
        while !Task.isCancelled {
            today = Day(at: Clock.now)
            await refresh()
            try? await Task.sleep(for: .seconds(30))
        }
    }

    func refreshInBackground() async {
        Self.scheduleBackgroundRefresh()
        await refresh()
        // Also without a new calendar: iOS holds only the nearest reminders, so the list needs topping up.
        await reminders.schedule(texts: texts)
    }

    private func refresh() async {
        let revision = calendar.revision
        await download.runIfDue()
        if calendar.revision != revision { planReminders() }
    }

    #if DEBUG || TRYOUT
    func sendSampleReminders() async -> Date? { await reminders.sendSamples(texts: texts) }
    #endif

    private func planReminders() {
        Task { await reminders.schedule(texts: texts) }
    }

    /// Also listed in Info.plist, see project.yml.
    nonisolated static let refreshTask = "ro.gunoisantandrei.refresh"

    /// iOS decides when it really runs, usually when the app is used regularly.
    static func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTask)
        request.earliestBeginDate = .now.addingTimeInterval(24 * 60 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }
}

enum Clock {
    /// Test builds can start on another day: GUNOI_NOW=2027-12-31T10:00:00Z
    static var now: Date {
        #if DEBUG
        if let text = ProcessInfo.processInfo.environment["GUNOI_NOW"],
           let date = try? Date(text, strategy: .iso8601) { return date }
        #endif
        return Date()
    }
}
