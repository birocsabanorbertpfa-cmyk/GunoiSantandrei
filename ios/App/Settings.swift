import Foundation

struct ReminderConfig: Equatable {
    var enabled: Bool
    var time: ClockTime
}

/// Everything the app remembers, apart from the calendar.
@MainActor
final class Settings {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Nil follows the phone.
    var language: Language? {
        get { defaults.string(forKey: "language").flatMap(Language.init) }
        set { defaults.set(newValue?.rawValue, forKey: "language") }
    }

    var reminder: ReminderConfig {
        get {
            let minutes = defaults.object(forKey: "reminder_time") as? Int ?? 19 * 60
            return ReminderConfig(
                enabled: defaults.bool(forKey: "reminder_enabled"),
                time: ClockTime(hour: minutes / 60, minute: minutes % 60)
            )
        }
        set {
            defaults.set(newValue.enabled, forKey: "reminder_enabled")
            defaults.set(newValue.time.hour * 60 + newValue.time.minute, forKey: "reminder_time")
        }
    }

    var reminderLog: ReminderLog {
        get {
            let planned = defaults.dictionary(forKey: "reminder_planned") as? [String: Date] ?? [:]
            return ReminderLog(
                remindedUntil: defaults.string(forKey: "reminded_until").flatMap { Day($0) },
                planned: Dictionary(uniqueKeysWithValues: planned.compactMap { key, date in
                    Day(key).map { ($0, date) }
                })
            )
        }
        set {
            defaults.set(newValue.remindedUntil?.iso, forKey: "reminded_until")
            defaults.set(
                Dictionary(uniqueKeysWithValues: newValue.planned.map { ($0.key.iso, $0.value) }),
                forKey: "reminder_planned"
            )
        }
    }
}
