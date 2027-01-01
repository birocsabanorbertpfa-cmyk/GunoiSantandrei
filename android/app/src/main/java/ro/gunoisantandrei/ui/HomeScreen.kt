package ro.gunoisantandrei.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import ro.gunoisantandrei.R
import ro.gunoisantandrei.domain.PickupCalendar
import ro.gunoisantandrei.domain.PickupDay
import ro.gunoisantandrei.domain.WasteType
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/** Page of the waste company where the calendar of every year appears. */
const val OFFICIAL_PAGE = "https://rervest.ro/utile/zona-metropolitana-oradea/"

@Composable
fun HomeScreen(calendar: PickupCalendar, today: LocalDate, onSettings: () -> Unit) {
    Screen(
        title = stringResource(R.string.app_name),
        action = {
            IconButton(onClick = onSettings) {
                Icon(painterResource(R.drawable.ic_settings), stringResource(R.string.settings))
            }
        },
    ) {
        Card(MaterialTheme.colorScheme.primaryContainer, MaterialTheme.colorScheme.onPrimaryContainer) {
            NextPickup(calendar.next(today), today)
        }
        Card { MonthCalendar(calendar, today) }
    }
}

/** Scrolling page with a title row, shared by every screen. */
@Composable
fun Screen(
    title: String,
    navigation: @Composable () -> Unit = {},
    action: @Composable () -> Unit = {},
    content: @Composable ColumnScope.() -> Unit,
) {
    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            modifier = Modifier.safeDrawingPadding().verticalScroll(rememberScrollState()),
        ) {
            Column(
                verticalArrangement = Arrangement.spacedBy(12.dp),
                modifier = Modifier.widthIn(max = 560.dp).padding(horizontal = 12.dp, vertical = 8.dp),
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    navigation()
                    Text(
                        title,
                        style = MaterialTheme.typography.titleLarge,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.weight(1f).padding(horizontal = 8.dp).semantics { heading() },
                    )
                    action()
                }
                content()
            }
        }
    }
}

@Composable
fun Card(
    color: Color = MaterialTheme.colorScheme.surface,
    contentColor: Color = MaterialTheme.colorScheme.onSurface,
    content: @Composable () -> Unit,
) {
    Surface(
        shape = RoundedCornerShape(28.dp),
        color = color,
        contentColor = contentColor,
        modifier = Modifier.fillMaxWidth(),
        content = content,
    )
}

@Composable
private fun NextPickup(days: List<PickupDay>, today: LocalDate) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.padding(20.dp)) {
        if (days.isEmpty()) {
            NoData(year = today.plusDays(7).year)
            return@Column
        }
        Column {
            Text(
                stringResource(R.string.next_pickup),
                style = MaterialTheme.typography.bodyMedium,
            )
            Text(
                daysUntil(ChronoUnit.DAYS.between(today, days.first().date).toInt()),
                style = MaterialTheme.typography.headlineLarge,
                fontWeight = FontWeight.Bold,
            )
        }
        days.forEach { day -> day.types.forEach { PickupRow(it, day.date.text()) } }
    }
}

@Composable
private fun daysUntil(days: Int): String = when (days) {
    0 -> stringResource(R.string.today)
    1 -> stringResource(R.string.tomorrow)
    else -> stringResource(R.string.in_days, days)
}

/** One pickup: big icon, [title] on top, what goes and in which container below. */
@Composable
fun PickupRow(type: WasteType, title: String) {
    val look = type.look
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier.semantics(mergeDescendants = true) {},
    ) {
        WasteTile(type, size = 48.dp)
        Column {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
            Text(
                "${stringResource(look.name)}, ${stringResource(look.container)}",
                style = MaterialTheme.typography.bodyLarge,
            )
        }
    }
}

@Composable
fun NoData(year: Int) {
    val uriHandler = LocalUriHandler.current
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(
            stringResource(R.string.no_data_title, year),
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.Bold,
        )
        Text(stringResource(R.string.no_data_body), style = MaterialTheme.typography.bodyMedium)
        TextButton(onClick = { uriHandler.openUri(OFFICIAL_PAGE) }) {
            Text(stringResource(R.string.official_calendar))
        }
    }
}
