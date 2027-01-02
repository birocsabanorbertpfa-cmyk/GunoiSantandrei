import SwiftUI
import WidgetKit

/// Always says the date, never "today" or "tomorrow".
struct WidgetView: View {
    let entry: WidgetEntry
    @Environment(\.widgetFamily) private var family

    private var texts: Texts { entry.texts }
    private var days: [PickupDay] { entry.moment.days }

    var body: some View {
        switch family {
        case .accessoryInline: inline
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .systemMedium: medium
        default: small
        }
    }

    // MARK: Home screen

    private var small: some View {
        VStack(alignment: .leading, spacing: 10) {
            if days.isEmpty {
                noData(.subheadline)
            }
            ForEach(days, id: \.date) { day in
                HStack(spacing: 8) {
                    WidgetIcons(types: day.types, size: 36)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(texts.shortDate(day.date)).font(.subheadline.bold()).lineLimit(1)
                        Text(texts.names(day.types)).font(.caption).lineLimit(2)
                    }
                    .minimumScaleFactor(0.8)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(Palette.onHero)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            if days.isEmpty {
                noData(.headline)
                Text(texts[.noDataBody]).font(.caption)
            } else {
                Text(texts[.nextPickup]).font(.caption)
            }
            ForEach(days, id: \.date) { day in
                HStack(spacing: 12) {
                    WidgetIcons(types: day.types, size: 42)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(texts.date(day.date)).font(.subheadline.bold())
                        Text("\(texts.names(day.types)), \(texts.containers(day.types))").font(.footnote)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(Palette.onHero)
    }

    // MARK: Lock screen: no colors there, the glyph and the words tell the waste type

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 4) {
            if days.isEmpty {
                noData(.caption)
            }
            ForEach(days, id: \.date) { day in
                HStack(spacing: 6) {
                    WidgetIcons(types: day.types, size: 24)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(texts.shortDate(day.date)).font(.caption.bold())
                        Text(texts.names(day.types)).font(.caption2)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let day = days.first {
                VStack(spacing: 0) {
                    WidgetIcons(types: Array(day.types.prefix(1)), size: 26)
                    Text(verbatim: "\(day.date.day).\(day.date.month).").font(.caption2.bold())
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(texts.date(day.date)): \(texts.names(day.types))")
            } else {
                Text(verbatim: "–").accessibilityLabel(texts(.noDataTitle, noDataYear))
            }
        }
    }

    @ViewBuilder
    private var inline: some View {
        if let day = days.first {
            Label {
                // One short line, and iOS puts today's day in front of it.
                Text("\(texts.shortestDate(day.date)) \(texts.names(day.types))")
            } icon: {
                day.types[0].icon
            }
        } else {
            Text(texts(.noDataTitle, noDataYear))
        }
    }

    private var noDataYear: Int { entry.moment.today.adding(days: 7).year }

    private func noData(_ font: Font) -> some View {
        Text(texts(.noDataTitle, noDataYear)).font(font.bold()).minimumScaleFactor(0.8)
    }
}

/// Colored tiles where the system draws in full color. Elsewhere (lock screen, tinted home screen) a tile
/// would swallow its glyph, so only the glyph is drawn.
private struct WidgetIcons: View {
    let types: [WasteType]
    let size: CGFloat
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        HStack(spacing: 2) {
            ForEach(types, id: \.self) { type in
                if renderingMode == .fullColor {
                    WasteTile(type: type, size: size)
                } else {
                    type.icon.resizable().frame(width: size, height: size).accessibilityHidden(true)
                }
            }
        }
        .widgetAccentable()
    }
}
