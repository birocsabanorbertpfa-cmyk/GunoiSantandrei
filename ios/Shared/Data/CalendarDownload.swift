import Foundation

/// Downloads naptar.json once a day. The app and the widget both use it, each for its own store.
@MainActor
struct CalendarDownload {
    let store: CalendarStore
    var defaults = UserDefaults.standard
    var fetch: @Sendable (URL) async throws -> (Data, URLResponse) = CalendarDownload.overNetwork

    static let url = URL(
        string: "https://raw.githubusercontent.com/birocsabanorbertpfa-cmyk/GunoiSantandrei/main/naptar/naptar.json"
    )!

    /// A little under a day, so a wake-up that comes daily is never a few minutes too early.
    private static let interval: TimeInterval = 20 * 60 * 60
    private static let lastCheckKey = "last_calendar_check"

    /// Without network it stays due; any answer from the server, good or bad, is enough until tomorrow.
    func runIfDue(now: Date = .now) async {
        let last = defaults.object(forKey: Self.lastCheckKey) as? Date
        if let last, last <= now, now.timeIntervalSince(last) < Self.interval { return }

        guard let (data, response) = try? await fetch(Self.url) else { return }
        defaults.set(now, forKey: Self.lastCheckKey)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let text = String(data: data, encoding: .utf8)
        else { return }
        store.offer(text)
    }

    private static let overNetwork: @Sendable (URL) async throws -> (Data, URLResponse) = { url in
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        return try await URLSession.shared.data(for: request)
    }
}
