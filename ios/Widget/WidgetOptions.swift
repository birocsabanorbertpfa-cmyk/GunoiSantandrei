import AppIntents

/// Long press > Edit Widget. The widget cannot see the language chosen in the app, that would need an
/// App Group, so it follows the phone unless it is switched to the other language here.
///
/// A switch and not a list of languages: in the simulator iOS hands over the chosen list item, but
/// App Intents does not recognise it in an app without a real signature, and the default comes back.
struct WidgetOptions: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "next_pickup"

    @Parameter(title: "Română ⇄ Magyar", default: false)
    var otherLanguage: Bool

    var texts: Texts {
        let automatic = Language.automatic
        return Texts(otherLanguage ? automatic.other : automatic)
    }
}
