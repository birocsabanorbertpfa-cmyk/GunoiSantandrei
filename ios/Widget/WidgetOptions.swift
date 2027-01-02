import AppIntents

/// Long press > Edit Widget. The widget cannot see the language chosen in the app, that would need an
/// App Group, so it follows the phone unless told otherwise here.
struct WidgetOptions: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "next_pickup"

    @Parameter(title: "Limba / Nyelv", default: .automatic)
    var language: WidgetLanguage
}

/// In both languages: iOS looks these texts up itself, and would mix the two on an English phone.
enum WidgetLanguage: String, AppEnum {
    case automatic, ro, hu

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Limba / Nyelv"
    static let caseDisplayRepresentations: [WidgetLanguage: DisplayRepresentation] = [
        .automatic: "Automat / Automatikus",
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
