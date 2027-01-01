# Gunoi Sântandrei

Android and iPhone app that shows when each kind of household waste is picked up in Sântandrei (Bihor, Romania).
No account, no ads, no tracking. Works offline. Romanian and Hungarian, light and dark mode.

This is not an official app of the town hall or of the waste company.
Dates come from the [official 2027 calendar](https://rervest.ro/wp-content/uploads/2026/12/3700-Santandrei-2027.pdf).

![Screenshots](docs/screenshots.png)

## Layout

- `naptar/naptar.json` – the pickup dates, the single source for every platform
- `android/` – native app: Kotlin, Jetpack Compose, WorkManager
- `ios/` – native app: Swift, SwiftUI, WidgetKit

## The calendar file

The app ships with `naptar.json` and downloads it from this repository once a day, so **a push to `main`
reaches users without a new release**. The app never computes dates: a year that is not in the file shows
as "not available yet". Broken or incomplete files are refused and the last good calendar stays in use.

To change or add dates:

1. Edit `naptar/naptar.json` on a branch. Keep the past years, add the new one next to them.
2. Increase `revision`.
3. Update `CalendarDataTest` if the rhythm changed, open a pull request and merge when the checks are green.

## Build

```bash
cd android
./gradlew testDebugUnitTest assembleDebug
```

Needs JDK 17 and the Android SDK. Release signing reads `android/keystore.properties`, which is never committed.

## iOS

Needs iOS 17. Same screens and rules as on Android, plus a widget for the home screen and the lock screen.

The Xcode project is generated, `ios/project.yml` is its source:

```bash
cd ios
brew install xcodegen
xcodegen generate
xcodebuild test -project GunoiSantandrei.xcodeproj -scheme GunoiSantandrei -destination "platform=iOS Simulator,name=iPhone 17"
```

Without a Mac, GitHub Actions does it: the *iOS* workflow runs the tests and uploads screenshots and an
**unsigned IPA** as artifacts.

How it differs from Android:

- **Reminders** are handed to iOS in advance, at most 60 pickups (over half a year). The list is topped up
  whenever the app is opened, and in the background when iOS allows it.
- **The widget** keeps its own calendar and downloads it itself. Sharing with the app would need an App Group,
  which is not dependable with a free Apple account. For the same reason it does not see the language chosen in
  the app: long press the widget, then *Edit Widget*.

### Installing on your own iPhone from Windows, with a free Apple account

1. Install the web versions of iTunes and iCloud (not the Microsoft Store ones) and
   [Sideloadly](https://sideloadly.io).
2. Download `gunoi-santandrei-unsigned-ipa` from the latest *iOS* run under *Actions* and unzip it.
3. Connect the iPhone by cable, drag `GunoiSantandrei.ipa` into Sideloadly, enter your Apple account, *Start*.
   Do not turn on the option that removes app extensions: the widget is one.
4. On the iPhone: *Settings > General > VPN & Device Management*, trust your account. Then
   *Settings > Privacy & Security > Developer Mode*, turn it on and restart.

The signature lasts 7 days, then repeat step 3 with the same account; the settings stay.
