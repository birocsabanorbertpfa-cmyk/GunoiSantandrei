import SwiftUI

/// Colors live in the asset catalog with a light and a dark value, shared by the app and the widget.
/// The values are those of the Android app; ContrastTests keeps every text above 4.5:1.
enum Palette {
    static let background = Color("background")
    static let surface = Color("surface")
    static let text = Color("text")
    static let textSoft = Color("textSoft")
    static let line = Color("line")
    static let accent = Color("accent")
    static let onAccent = Color("onAccent")
    static let hero = Color("hero")
    static let onHero = Color("onHero")
    static let notice = Color("notice")
    static let onNotice = Color("onNotice")
}

extension WasteType {
    var color: Color { Color("waste" + rawValue.capitalized) }
    var onColor: Color { Color("onWaste" + rawValue.capitalized) }
    /// One-color glyph, its shape alone tells the waste type too.
    var icon: Image { Image(rawValue) }
}

/// The colored icon of a waste type: a glyph on a rounded tile, readable on any background.
struct WasteTile: View {
    let type: WasteType
    let size: CGFloat

    var body: some View {
        type.icon
            .resizable()
            .frame(width: size * 0.62, height: size * 0.62)
            .foregroundStyle(type.onColor)
            .frame(width: size, height: size)
            .background(type.color, in: .rect(cornerRadius: size * 0.32, style: .continuous))
            .accessibilityHidden(true)
    }
}
