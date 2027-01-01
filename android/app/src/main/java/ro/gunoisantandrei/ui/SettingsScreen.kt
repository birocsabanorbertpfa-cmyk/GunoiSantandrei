package ro.gunoisantandrei.ui

import androidx.activity.compose.BackHandler
import androidx.appcompat.app.AppCompatDelegate
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.os.LocaleListCompat
import ro.gunoisantandrei.BuildConfig
import ro.gunoisantandrei.R
import ro.gunoisantandrei.domain.WasteType
import ro.gunoisantandrei.reminder.ReminderConfig

@Composable
fun SettingsScreen(
    reminder: ReminderConfig,
    onReminderChange: (ReminderConfig) -> Unit,
    officialCalendar: String,
    onBack: () -> Unit,
) {
    BackHandler(onBack = onBack)
    Screen(
        title = stringResource(R.string.settings),
        navigation = {
            IconButton(onClick = onBack) {
                Icon(painterResource(R.drawable.ic_back), stringResource(R.string.back))
            }
        },
    ) {
        Section(R.string.reminder) { ReminderSection(reminder, onReminderChange) }
        Section(R.string.language) { LanguagePicker() }
        Section(R.string.waste_types) { WasteType.entries.forEach { WasteRow(it) } }
        Section(R.string.about) { About(officialCalendar) }
    }
}

@Composable
private fun Section(title: Int, content: @Composable ColumnScope.() -> Unit) {
    Card {
        Column(verticalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.padding(20.dp)) {
            Text(
                stringResource(title),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold,
                modifier = Modifier.semantics { heading() },
            )
            content()
        }
    }
}

/** Android keeps the choice itself, and on 13+ shows the same one in the system settings. */
@Composable
private fun LanguagePicker() {
    val current = AppCompatDelegate.getApplicationLocales().get(0)?.language
    val options = listOf(null to stringResource(R.string.language_auto), "ro" to "Română", "hu" to "Magyar")
    SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
        options.forEachIndexed { index, (tag, label) ->
            SegmentedButton(
                selected = current == tag,
                onClick = {
                    AppCompatDelegate.setApplicationLocales(
                        if (tag == null) LocaleListCompat.getEmptyLocaleList() else LocaleListCompat.forLanguageTags(tag),
                    )
                },
                shape = SegmentedButtonDefaults.itemShape(index, options.size),
                icon = {},
            ) { Text(label, maxLines = 1) }
        }
    }
}

@Composable
private fun WasteRow(type: WasteType) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        modifier = Modifier.semantics(mergeDescendants = true) {},
    ) {
        WasteTile(type, size = 40.dp)
        Column {
            Text(stringResource(type.look.name), style = MaterialTheme.typography.bodyLarge)
            Text(
                stringResource(type.look.container),
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

@Composable
private fun About(officialCalendar: String) {
    val uriHandler = LocalUriHandler.current
    Text(stringResource(R.string.not_official), style = MaterialTheme.typography.bodyMedium)
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .clickable { uriHandler.openUri(officialCalendar) }
            .heightIn(min = 48.dp),
    ) {
        Text(
            stringResource(R.string.official_calendar),
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.primary,
            modifier = Modifier.weight(1f),
        )
        Icon(
            painterResource(R.drawable.ic_open),
            contentDescription = null,
            tint = MaterialTheme.colorScheme.primary,
            modifier = Modifier.size(20.dp),
        )
    }
    Text(
        stringResource(R.string.version, BuildConfig.VERSION_NAME),
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
}
