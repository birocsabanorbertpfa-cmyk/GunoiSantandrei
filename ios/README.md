# Gunoi Sântandrei for iPhone

Needs iOS 17. Same screens and rules as on Android, plus a widget for the home screen and the lock screen.

The Xcode project is generated, `project.yml` is its source:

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
  the app and follows the phone; to switch it, long press it, then *Edit Widget*, *Română ⇄ Magyar*.

## Installing on your own iPhone from Windows, with a free Apple account

1. Install the web versions of iTunes and iCloud (not the Microsoft Store ones) and
   [Sideloadly](https://sideloadly.io).
2. Download `gunoi-santandrei-unsigned-ipa` from the latest *iOS* run under *Actions* and unzip it.
3. Connect the iPhone by cable, drag `GunoiSantandrei.ipa` into Sideloadly, enter your Apple account, *Start*.
   Do not turn on the option that removes app extensions: the widget is one.
4. On the iPhone: *Settings > General > VPN & Device Management*, trust your account. Then
   *Settings > Privacy & Security > Developer Mode*, turn it on and restart.

The signature lasts 7 days, then repeat step 3 with the same account; the settings stay.
