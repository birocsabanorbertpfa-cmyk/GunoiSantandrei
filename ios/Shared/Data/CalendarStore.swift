import Foundation
import Observation

/// Holds the calendar in use: the last good download, or the one bundled in the app.
///
/// The app and the widget each have their own store. Sharing one would need an App Group, and that is not
/// dependable when the app is installed with a free Apple account.
@MainActor
@Observable
final class CalendarStore {
    private(set) var calendar: PickupCalendar
    @ObservationIgnored private let saved: URL

    /// - Parameters:
    ///   - saved: where the last good download is kept
    ///   - bundled: content of the naptar.json shipped with this app version
    init(saved: URL, bundled: String) {
        self.saved = saved
        guard let shipped = try? parseCalendar(bundled) else { fatalError("the bundled naptar.json is broken") }
        let downloaded = (try? String(contentsOf: saved, encoding: .utf8)).flatMap { try? parseCalendar($0) }
        if let downloaded, downloaded.revision >= shipped.revision {
            calendar = downloaded
        } else {
            calendar = shipped
        }
    }

    convenience init() {
        self.init(
            saved: URL.applicationSupportDirectory.appending(path: "naptar.json"),
            bundled: Self.bundledText
        )
    }

    /// The repository's naptar/naptar.json, copied in at build time.
    nonisolated static var bundledText: String {
        guard let url = Bundle.main.url(forResource: "naptar", withExtension: "json"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { fatalError("naptar.json is missing from the bundle") }
        return text
    }

    /// Takes over a downloaded file if it is valid and not older. Returns whether it was accepted.
    @discardableResult
    func offer(_ text: String) -> Bool {
        guard let candidate = try? parseCalendar(text),
              candidate.revision >= calendar.revision,
              candidate.years.isSuperset(of: calendar.years)
        else { return false }

        // If it cannot be saved, it is still good until the next start.
        try? FileManager.default.createDirectory(
            at: saved.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try? Data(text.utf8).write(to: saved, options: .atomic)
        calendar = candidate
        return true
    }
}
