import SwiftUI
import UserNotifications

/// The switch is on only if the phone really lets the notification through.
struct ReminderSection: View {
    @Environment(AppModel.self) private var model
    @Environment(\.texts) private var texts
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    /// Nil until iOS has answered.
    @State private var allowed: Bool?
    @State private var refused = false

    private var config: ReminderConfig { model.reminder }
    private var isOn: Bool { config.enabled && allowed != false }

    var body: some View {
        Group {
            Toggle(texts[.reminderSwitch], isOn: Binding(get: { isOn }, set: { turn(on: $0) }))
                .font(.callout)
                .tint(Palette.accent)
            if isOn {
                DatePicker(
                    texts[.reminderTime],
                    // Not `set: setTime`: that crashes the compiler of Xcode 26.6.
                    selection: Binding(get: { Self.date(config.time) }, set: { setTime($0) }),
                    displayedComponents: .hourAndMinute
                )
                .font(.callout)
                // The picker only carries hours and minutes, so it must not know about summer time.
                .environment(\.timeZone, utc.timeZone)
                .environment(\.calendar, utc)
            } else if allowed == false, refused || config.enabled {
                Text(texts[.reminderBlocked]).font(.subheadline)
                Button(texts[.openPhoneSettings]) {
                    openURL(URL(string: UIApplication.openNotificationSettingsURLString)!)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .frame(minHeight: 44)
            }
        }
        // The permission can change in the system settings while we are away.
        .task(id: scenePhase) {
            if scenePhase == .active { await readPermission() }
        }
    }

    private func readPermission() async {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        allowed = status == .authorized || status == .provisional || status == .ephemeral
    }

    /// Permission is asked only here, when the switch is turned on. iOS asks once; after a refusal it
    /// answers at once with no, and the way to the phone's settings is shown.
    private func turn(on: Bool) {
        guard on else {
            model.change(ReminderConfig(enabled: false, time: config.time))
            return
        }
        Task {
            let granted = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            allowed = granted == true
            refused = granted != true
            if granted == true { model.change(ReminderConfig(enabled: true, time: config.time)) }
        }
    }

    private func setTime(_ date: Date) {
        let parts = utc.dateComponents([.hour, .minute], from: date)
        model.change(ReminderConfig(
            enabled: config.enabled, time: ClockTime(hour: parts.hour!, minute: parts.minute!)
        ))
    }

    private static func date(_ time: ClockTime) -> Date {
        utc.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: time.hour, minute: time.minute))!
    }
}
