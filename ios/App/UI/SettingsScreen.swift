import SwiftUI

struct SettingsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.texts) private var texts

    var body: some View {
        Page {
            Section(title: texts[.reminder]) { ReminderSection() }
            // An app cannot place its widget on iOS, so this tells how to.
            Section(title: texts[.widget]) {
                Text(texts[.widgetDescription]).font(.subheadline)
                ForEach(widgetSteps, id: \.self) { step in
                    Text(texts[step]).font(.subheadline).foregroundStyle(Palette.textSoft)
                }
            }
            Section(title: texts[.language]) { languagePicker }
            Section(title: texts[.wasteTypes]) {
                ForEach(WasteType.allCases, id: \.self, content: wasteRow)
            }
            Section(title: texts[.about]) { about }
        }
        .navigationTitle(Text(texts[.settings]))
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Since iOS 18 the menu of the app icon can turn the icon into the widget.
    private var widgetSteps: [Texts.Key] {
        if #available(iOS 18, *) { return [.widgetHome, .widgetLock, .widgetLanguage] }
        return [.widgetHomeIOS17, .widgetLock, .widgetLanguage]
    }

    private var languagePicker: some View {
        Picker(texts[.language], selection: Binding(get: { model.language }, set: { model.choose($0) })) {
            Text(texts[.languageAuto]).tag(Language?.none)
            Text(verbatim: "Română").tag(Language?.some(.ro))
            Text(verbatim: "Magyar").tag(Language?.some(.hu))
        }
        .pickerStyle(.segmented)
    }

    private func wasteRow(_ type: WasteType) -> some View {
        HStack(spacing: 12) {
            WasteTile(type: type, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(texts.name(type)).font(.callout)
                Text(texts.container(type)).font(.subheadline).foregroundStyle(Palette.textSoft)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var about: some View {
        Text(texts[.notOfficial]).font(.subheadline)
        Link(destination: model.officialCalendar) {
            HStack {
                Text(texts[.officialCalendar]).font(.callout)
                Spacer()
                Image(systemName: "arrow.up.right.square").accessibilityHidden(true)
            }
            .foregroundStyle(Palette.accent)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        Text(texts(.version, Self.version)).font(.footnote).foregroundStyle(Palette.textSoft)
    }

    private static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
}

private struct Section<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.headline).accessibilityAddTraits(.isHeader)
                content
            }
            .padding(20)
        }
    }
}
