import SwiftUI

struct HomeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.texts) private var texts

    var body: some View {
        NavigationStack {
            Page {
                Card(color: Palette.hero, contentColor: Palette.onHero) {
                    NextPickup(days: model.calendar.next(from: model.today), today: model.today)
                }
                ForEach(model.notices, id: \.self) { notice in
                    Card(color: Palette.notice, contentColor: Palette.onNotice) { NoticeText(notice: notice) }
                }
                Card { MonthCalendar(calendar: model.calendar, today: model.today) }
            }
            .navigationTitle(Text(verbatim: "Gunoi Sântandrei"))
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                NavigationLink {
                    SettingsScreen()
                } label: {
                    Label(texts[.settings], systemImage: "slider.horizontal.3")
                }
            }
        }
    }
}

/// Scrolling page shared by every screen.
struct Page<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 12) { content }
                .frame(maxWidth: 560)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
        }
        .background(Palette.background)
    }
}

struct Card<Content: View>: View {
    var color = Palette.surface
    var contentColor = Palette.text
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(contentColor)
            .background(color, in: .rect(cornerRadius: 28, style: .continuous))
    }
}

private struct NextPickup: View {
    let days: [PickupDay]
    let today: Day
    @Environment(\.texts) private var texts

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let first = days.first {
                VStack(alignment: .leading, spacing: 0) {
                    Text(texts[.nextPickup]).font(.subheadline)
                    Text(daysUntil(today.days(until: first.date))).font(.largeTitle.bold())
                }
                .accessibilityElement(children: .combine)
                ForEach(days, id: \.date) { day in
                    ForEach(day.types, id: \.self) { PickupRow(type: $0, title: texts.date(day.date)) }
                }
            } else {
                NoData(year: today.adding(days: 7).year)
            }
        }
        .padding(20)
    }

    private func daysUntil(_ days: Int) -> String {
        switch days {
        case 0: texts[.today]
        case 1: texts[.tomorrow]
        default: texts(.inDays, days)
        }
    }
}

private struct NoticeText: View {
    let notice: Notice
    @Environment(\.texts) private var texts

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image("notice").accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(notice.title[texts.language.rawValue] ?? "").font(.headline)
                Text(notice.text[texts.language.rawValue] ?? "").font(.subheadline)
                if let link = notice.link.flatMap({ URL(string: $0) }) {
                    Link(destination: link) {
                        Text(texts[.noticeDetails]).underline()
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.onNotice)
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                }
            }
        }
        .padding(20)
    }
}

/// One pickup: big icon, `title` on top, what goes and in which container below.
struct PickupRow: View {
    let type: WasteType
    let title: String
    @Environment(\.texts) private var texts

    var body: some View {
        HStack(spacing: 12) {
            WasteTile(type: type, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text("\(texts.name(type)), \(texts.container(type))").font(.callout)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct NoData: View {
    let year: Int
    @Environment(\.texts) private var texts

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(texts(.noDataTitle, year)).font(.headline)
            Text(texts[.noDataBody]).font(.subheadline)
            Link(texts[.officialCalendar], destination: AppModel.officialPage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .frame(minHeight: 44)
        }
    }
}
