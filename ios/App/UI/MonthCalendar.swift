import SwiftUI

struct MonthCalendar: View {
    let calendar: PickupCalendar
    let today: Day

    /// Nil follows today, also past midnight.
    @State private var picked: Day?
    /// Nil until the first turn: the calendar opens on the current month.
    @State private var shownMonth: Month?
    @ScaledMetric(relativeTo: .footnote) private var cellHeight = 62
    @Environment(\.texts) private var texts

    private static let rowSpacing: CGFloat = 4

    var body: some View {
        let thisMonth = Month(of: today)
        // From the first known month to one past the last, where the "no calendar yet" note shows.
        let first = min(calendar.firstMonth, thisMonth)
        let last = max(calendar.lastMonth.adding(months: 1), thisMonth)
        let month = min(max(shownMonth ?? thisMonth, first), last)
        let selected = picked ?? today

        VStack(spacing: 0) {
            header(month, first: first, last: last)
            weekdayRow
            pager(month, first: first, last: last, selected: selected)
            if calendar.hasData(for: selected) {
                Rectangle().fill(Palette.line).frame(height: 1).padding(.vertical, 12)
                SelectedDay(date: selected, types: calendar.types(on: selected))
                    .padding(.horizontal, 8)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 14)
        // Day numbers must fit seven in a row; VoiceOver and the line below say the rest.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func header(_ month: Month, first: Month, last: Month) -> some View {
        HStack {
            turnButton("chevron.left", texts[.previousMonth], to: month.adding(months: -1), enabled: month > first)
            Text(texts.month(month)).font(.headline).frame(maxWidth: .infinity)
            turnButton("chevron.right", texts[.nextMonth], to: month.adding(months: 1), enabled: month < last)
        }
    }

    private func turnButton(_ symbol: String, _ label: String, to month: Month, enabled: Bool) -> some View {
        Button {
            withAnimation { shownMonth = month }
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .foregroundStyle(enabled ? Palette.text : Palette.textSoft.opacity(0.5))
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private var weekdayRow: some View {
        HStack(spacing: 3) {
            ForEach(texts.weekdays, id: \.self) { name in
                Text(name)
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundStyle(Palette.textSoft)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.bottom, 4)
        .accessibilityHidden(true)
    }

    private func pager(_ month: Month, first: Month, last: Month, selected: Day) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach((0...first.months(until: last)).map { first.adding(months: $0) }, id: \.self) { month in
                    Group {
                        if calendar.years.contains(month.year) {
                            grid(month, selected: selected)
                        } else {
                            NoData(year: month.year).padding(12)
                        }
                    }
                    .containerRelativeFrame(.horizontal, alignment: .topLeading)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: Binding(get: { month }, set: { if let turned = $0 { shownMonth = turned } }))
        .frame(height: height(of: month))
        .animation(.snappy, value: month)
    }

    /// The calendar is as tall as the month on show: four to six weeks.
    private func height(of month: Month) -> CGFloat {
        let rows = CGFloat(month.weeks.count)
        return rows * cellHeight + (rows - 1) * Self.rowSpacing
    }

    private func grid(_ month: Month, selected: Day) -> some View {
        VStack(spacing: Self.rowSpacing) {
            ForEach(Array(month.weeks.enumerated()), id: \.offset) { _, week in
                HStack(spacing: 3) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, date in
                        if let date {
                            Button { picked = date } label: {
                                DayCell(
                                    date: date, types: calendar.types(on: date),
                                    isToday: date == today, isSelected: date == selected
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(spoken(date))
                            .accessibilityAddTraits(date == selected ? .isSelected : [])
                            .accessibilityIdentifier(date.iso)
                        } else {
                            Color.clear
                        }
                    }
                }
                .frame(height: cellHeight)
            }
        }
    }

    private func spoken(_ date: Day) -> String {
        let types = calendar.types(on: date)
        return "\(texts.date(date)): \(types.isEmpty ? texts[.noPickup] : texts.names(types))"
    }
}

private struct DayCell: View {
    let date: Day
    let types: [WasteType]
    let isToday: Bool
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 3) {
            Text(verbatim: "\(date.day)")
                .font(.footnote.weight(types.isEmpty && !isToday ? .regular : .bold))
                .foregroundStyle(isToday ? Palette.onAccent : types.isEmpty ? Palette.textSoft : Palette.text)
                .padding(.horizontal, 7)
                .background(isToday ? Palette.accent : .clear, in: .capsule)
            HStack(spacing: 2) {
                // Two kinds on one day do not happen in 2027, but must still fit in the cell.
                ForEach(types, id: \.self) { WasteTile(type: $0, size: types.count == 1 ? 32 : 20) }
            }
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(isSelected ? Palette.line : .clear, in: .rect(cornerRadius: 14, style: .continuous))
        .contentShape(.rect)
    }
}

private struct SelectedDay: View {
    let date: Day
    let types: [WasteType]
    @Environment(\.texts) private var texts

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(types, id: \.self) { PickupRow(type: $0, title: texts.date(date)) }
            if types.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text(texts.date(date)).font(.headline)
                    Text(texts[.noPickup]).font(.callout)
                }
                .frame(minHeight: 48)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
