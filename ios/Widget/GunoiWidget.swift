import AppIntents
import SwiftUI
import WidgetKit

@main
struct GunoiWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "next-pickup", intent: WidgetOptions.self, provider: Provider()) { entry in
            WidgetView(entry: entry)
                .containerBackground(Palette.hero, for: .widget)
        }
        .configurationDisplayName("next_pickup")
        .description("widget_info")
        .supportedFamilies([
            .systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline,
        ])
    }
}

/// Long press > Edit Widget. The widget cannot see the language chosen in the app, that would need an
/// App Group, so it follows the phone unless told otherwise here.
struct WidgetOptions: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "next_pickup"

    @Parameter(title: "language", default: .automatic)
    var language: WidgetLanguage
}

enum WidgetLanguage: String, AppEnum {
    case automatic, ro, hu

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "language"
    static let caseDisplayRepresentations: [WidgetLanguage: DisplayRepresentation] = [
        .automatic: "language_auto",
        .ro: "Română",
        .hu: "Magyar",
    ]

    var texts: Texts {
        switch self {
        case .automatic: Texts(.automatic)
        case .ro: Texts(.ro)
        case .hu: Texts(.hu)
        }
    }
}

struct WidgetEntry: TimelineEntry {
    let moment: WidgetMoment
    let texts: Texts

    var date: Date { moment.start }
}

struct Provider: AppIntentTimelineProvider {
    /// Days handed to iOS in advance, in case it does not ask again for a while.
    private static let days = 30

    func placeholder(in context: Context) -> WidgetEntry {
        // The bundled calendar was checked by the tests of this very build.
        let calendar = try! parseCalendar(CalendarStore.bundledText)
        return WidgetEntry(moment: calendar.widgetMoments(now: .now, count: 1)[0], texts: Texts(.automatic))
    }

    func snapshot(for options: WidgetOptions, in context: Context) async -> WidgetEntry {
        await entries(count: 1, texts: options.language.texts)[0]
    }

    func timeline(for options: WidgetOptions, in context: Context) async -> Timeline<WidgetEntry> {
        let store = await CalendarStore()
        await CalendarDownload(store: store).runIfDue()
        let moments = await store.calendar.widgetMoments(now: .now, count: Self.days)
        // Asks again in a day for a fresh calendar; until then midnight needs no one.
        return Timeline(
            entries: moments.map { WidgetEntry(moment: $0, texts: options.language.texts) },
            policy: .after(.now.addingTimeInterval(24 * 60 * 60))
        )
    }

    private func entries(count: Int, texts: Texts) async -> [WidgetEntry] {
        await CalendarStore().calendar.widgetMoments(now: .now, count: count)
            .map { WidgetEntry(moment: $0, texts: texts) }
    }
}
