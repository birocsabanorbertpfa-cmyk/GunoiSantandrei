import Foundation
import UserNotifications

/// Plans the "evening before" notifications. iOS shows them by itself, without starting the app,
/// so they are handed over in advance.
@MainActor
final class Reminders {
    /// iOS keeps 64 waiting notifications per app. Two or so a week, that is more than half a year ahead.
    static let limit = 60

    private let store: CalendarStore
    private let settings: Settings
    private let center = UNUserNotificationCenter.current()
    private let presenter = ForegroundPresenter()
    private var lastRun: Task<Void, Never>?

    init(store: CalendarStore, settings: Settings) {
        self.store = store
        self.settings = settings
        center.delegate = presenter
    }

    /// Sets, moves or cancels the notifications; safe to call any time.
    func schedule(texts: Texts) async {
        let now = Clock.now
        let config = settings.reminder
        var log = settings.reminderLog
        log.settle(now: now)
        let reminders = config.enabled
            ? store.calendar.reminders(
                now: now, time: config.time, remindedUntil: log.remindedUntil, limit: Self.limit
            )
            : []
        log.plan(reminders, now: now)
        settings.reminderLog = log

        let lastKnown = store.calendar.days.last?.date
        var requests: [UNNotificationRequest] = []
        for reminder in reminders {
            requests.append(Self.pickup(reminder, texts: texts, now: now))
            if reminder.day.date == lastKnown {
                requests.append(Self.noData(reminder, texts: texts, now: now))
            }
        }

        // One run at a time, or an older plan could overwrite a newer one.
        let previous = lastRun
        let run = Task {
            await previous?.value
            await apply(requests, today: Day(at: now), log: log)
        }
        lastRun = run
        await run.value
    }

    private func apply(_ requests: [UNNotificationRequest], today: Day, log: ReminderLog) async {
        let wanted = Set(requests.map(\.identifier))
        let waiting = await center.pendingNotificationRequests().map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: waiting.filter { id in
            // One that is due this very second counts as announced, so it must be left to ring.
            let isDue = Self.day(of: id).map { day in log.remindedUntil.map { day <= $0 } ?? false } ?? false
            return !wanted.contains(id) && !isDue
        })
        for request in requests { try? await center.add(request) }

        // A reminder is of no use after its day.
        let shown = await center.deliveredNotifications().map(\.request.identifier)
        center.removeDeliveredNotifications(withIdentifiers: shown.filter { id in
            id.hasPrefix(Self.pickupPrefix) && (Self.day(of: id).map { $0 < today } ?? true)
        })
    }

    nonisolated static let pickupPrefix = "pickup-"
    nonisolated static let noDataPrefix = "no-data-"

    nonisolated private static func day(of identifier: String) -> Day? { Day(String(identifier.suffix(10))) }

    /// Says the date, never "tomorrow": the notification may still be there the next morning.
    nonisolated static func pickup(_ reminder: Reminder, texts: Texts, now: Date) -> UNNotificationRequest {
        request(
            pickupPrefix + reminder.day.date.iso, for: reminder, now: now,
            title: texts.names(reminder.day.types),
            body: "\(texts.date(reminder.day.date)) · \(texts.containers(reminder.day.types))"
        )
    }

    /// Goes out together with the last known pickup.
    nonisolated static func noData(_ reminder: Reminder, texts: Texts, now: Date) -> UNNotificationRequest {
        request(
            noDataPrefix + reminder.day.date.iso, for: reminder, now: now,
            title: texts(.noDataTitle, reminder.day.date.year + 1),
            body: texts[.noDataBody]
        )
    }

    nonisolated private static func request(
        _ identifier: String, for reminder: Reminder, now: Date, title: String, body: String
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        // Without a trigger it is shown at once.
        let trigger = reminder.at > now
            ? UNCalendarNotificationTrigger(
                dateMatching: santandrei.dateComponents(
                    [.calendar, .timeZone, .year, .month, .day, .hour, .minute], from: reminder.at
                ),
                repeats: false
            )
            : nil
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }
}

/// Shows the notification also when the app happens to be open.
private final class ForegroundPresenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
