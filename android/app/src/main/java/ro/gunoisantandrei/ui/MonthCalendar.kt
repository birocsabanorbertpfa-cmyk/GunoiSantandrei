package ro.gunoisantandrei.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch
import ro.gunoisantandrei.R
import ro.gunoisantandrei.domain.PickupCalendar
import ro.gunoisantandrei.domain.WasteType
import ro.gunoisantandrei.domain.weeks
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.YearMonth
import java.time.format.TextStyle
import java.time.temporal.ChronoUnit

@Composable
fun MonthCalendar(calendar: PickupCalendar, today: LocalDate) {
    val thisMonth = YearMonth.from(today)
    // From the first known month to one past the last, where the "no calendar yet" note shows.
    val first = minOf(calendar.firstMonth, thisMonth)
    val last = maxOf(calendar.lastMonth.plusMonths(1), thisMonth)
    val pager = rememberPagerState(initialPage = first.monthsUntil(thisMonth)) { first.monthsUntil(last) + 1 }
    val scope = rememberCoroutineScope()
    // Null follows today, also past midnight.
    var picked by rememberSaveable { mutableStateOf<LocalDate?>(null) }
    val selected = picked ?: today

    Column(modifier = Modifier.padding(horizontal = 8.dp, vertical = 12.dp)) {
        MonthHeader(
            month = first.plusMonths(pager.currentPage.toLong()),
            canGoBack = pager.currentPage > 0,
            canGoForward = pager.currentPage < pager.pageCount - 1,
            onTurn = { step -> scope.launch { pager.animateScrollToPage(pager.currentPage + step) } },
        )
        WeekdayRow()
        HorizontalPager(state = pager, verticalAlignment = Alignment.Top) { page ->
            val month = first.plusMonths(page.toLong())
            if (month.year in calendar.years) {
                MonthGrid(month, calendar, today, selected, onSelect = { picked = it })
            } else {
                Column(Modifier.fillMaxWidth().padding(12.dp)) { NoData(month.year) }
            }
        }
        if (calendar.hasDataFor(selected)) {
            HorizontalDivider(Modifier.padding(vertical = 12.dp), color = MaterialTheme.colorScheme.outlineVariant)
            SelectedDay(selected, calendar.typesOn(selected))
        }
    }
}

private fun YearMonth.monthsUntil(other: YearMonth): Int = ChronoUnit.MONTHS.between(this, other).toInt()

@Composable
private fun MonthHeader(month: YearMonth, canGoBack: Boolean, canGoForward: Boolean, onTurn: (Int) -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        IconButton(onClick = { onTurn(-1) }, enabled = canGoBack) {
            Icon(painterResource(R.drawable.ic_chevron_left), stringResource(R.string.previous_month))
        }
        Text(
            month.text(),
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.Bold,
            textAlign = TextAlign.Center,
            modifier = Modifier.weight(1f),
        )
        IconButton(onClick = { onTurn(1) }, enabled = canGoForward) {
            Icon(painterResource(R.drawable.ic_chevron_right), stringResource(R.string.next_month))
        }
    }
}

@Composable
private fun WeekdayRow() {
    val locale = stringsLocale()
    Row(Modifier.padding(bottom = 4.dp).clearAndSetSemantics {}) {
        DayOfWeek.entries.forEach { day ->
            Text(
                day.getDisplayName(TextStyle.SHORT_STANDALONE, locale).removeSuffix("."),
                fontSize = 12.sp,
                textAlign = TextAlign.Center,
                maxLines = 1,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.weight(1f),
            )
        }
    }
}

@Composable
private fun MonthGrid(
    month: YearMonth,
    calendar: PickupCalendar,
    today: LocalDate,
    selected: LocalDate,
    onSelect: (LocalDate) -> Unit,
) {
    val weeks = remember(month) { month.weeks() }
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        weeks.forEach { week ->
            Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                week.forEach { date ->
                    if (date == null) {
                        Spacer(Modifier.weight(1f))
                    } else {
                        DayCell(
                            date = date,
                            types = calendar.typesOn(date),
                            isToday = date == today,
                            isSelected = date == selected,
                            onClick = { onSelect(date) },
                            modifier = Modifier.weight(1f),
                        )
                    }
                }
            }
        }
    }
}

private val CellShape = RoundedCornerShape(14.dp)

@Composable
private fun DayCell(
    date: LocalDate,
    types: List<WasteType>,
    isToday: Boolean,
    isSelected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val colors = MaterialTheme.colorScheme
    val names = types.map { stringResource(it.look.name) }.ifEmpty { listOf(stringResource(R.string.no_pickup)) }
    val description = "${date.text()}: ${names.joinToString()}"

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(3.dp),
        modifier = modifier
            .heightIn(min = 62.dp)
            .clip(CellShape)
            .background(if (isSelected) colors.outlineVariant else Color.Transparent)
            .selectable(selected = isSelected, onClick = onClick)
            .semantics { contentDescription = description }
            .padding(vertical = 4.dp),
    ) {
        Text(
            date.dayOfMonth.toString(),
            fontSize = 13.sp,
            lineHeight = 18.sp,
            fontWeight = if (types.isNotEmpty() || isToday) FontWeight.Bold else FontWeight.Normal,
            color = when {
                isToday -> colors.onPrimary
                types.isNotEmpty() -> colors.onSurface
                else -> colors.onSurfaceVariant
            },
            modifier = Modifier
                .background(if (isToday) colors.primary else Color.Transparent, CircleShape)
                .padding(horizontal = 7.dp)
                .clearAndSetSemantics {},
        )
        Row(horizontalArrangement = Arrangement.spacedBy(2.dp)) {
            // Two kinds on one day do not happen in 2027, but must still fit in the cell.
            types.forEach { WasteTile(it, size = if (types.size == 1) 32.dp else 20.dp) }
        }
    }
}

@Composable
private fun SelectedDay(date: LocalDate, types: List<WasteType>) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(horizontal = 8.dp)) {
        types.forEach { PickupRow(it, date.text()) }
        if (types.isEmpty()) {
            Column(Modifier.heightIn(min = 44.dp), verticalArrangement = Arrangement.Center) {
                Text(date.text(), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                Text(stringResource(R.string.no_pickup), style = MaterialTheme.typography.bodyLarge)
            }
        }
    }
}
