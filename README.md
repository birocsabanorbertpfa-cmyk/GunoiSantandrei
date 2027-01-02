# Gunoi Sântandrei

Android app that shows when each kind of household waste is picked up in Sântandrei (Bihor, Romania).
Home screen widget and an evening-before reminder. No account, no ads, no tracking. Works offline. Romanian and Hungarian, light and dark mode.

This is not an official app of the town hall or of the waste company.
Dates come from the [official 2027 calendar](https://rervest.ro/wp-content/uploads/2026/12/3700-Santandrei-2027.pdf).

![Screenshots](docs/screenshots.png)

## Layout

- `naptar/naptar.json` – the pickup dates, the single source for every platform
- `android/` – native app: Kotlin, Jetpack Compose, Glance, WorkManager
- `ios/` – native app: Swift, SwiftUI, WidgetKit; see [ios/README.md](ios/README.md)

## The calendar file

The app ships with `naptar.json` and downloads it from this repository once a day, so **a push to `main`
reaches users without a new release**. The app never computes dates: a year that is not in the file shows
as "not available yet". Broken or incomplete files are refused and the last good calendar stays in use.

To change or add dates:

1. Edit `naptar/naptar.json` on a branch. Keep the past years, add the new one next to them.
2. Increase `revision`.
3. Update `CalendarDataTest` if the rhythm changed, open a pull request and merge when the checks are green.

### Notices

For things outside the yearly calendar, like a green waste campaign. Shown on the home screen from `from` to
`until`, both included, then it disappears by itself. `notices` stands next to `years`; `link` is optional.

```json
"notices": [
  {
    "from": "2027-04-01",
    "until": "2027-04-14",
    "title": { "ro": "Deșeuri vegetale", "hu": "Zöldhulladék" },
    "text": { "ro": "4–14 aprilie, pe străzi.", "hu": "Április 4–14., utcánként más napon." },
    "link": "https://www.primariasantandrei.ro/..."
  }
]
```

Increase `revision` here too. Versions before 0.5 ignore notices.

## Build

```bash
cd android
./gradlew testDebugUnitTest assembleDebug
```

`assembleTryout` makes the version for our own phones: the release build plus sample notifications in Settings.

Needs JDK 17 and the Android SDK. Release signing reads `android/keystore.properties`, which is never committed.
