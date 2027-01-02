package ro.gunoisantandrei.ui

import android.Manifest
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TimePicker
import androidx.compose.material3.rememberTimePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.app.NotificationManagerCompat
import androidx.lifecycle.compose.LifecycleResumeEffect
import ro.gunoisantandrei.BuildConfig
import ro.gunoisantandrei.GunoiApp
import ro.gunoisantandrei.R
import ro.gunoisantandrei.reminder.ReminderConfig
import java.time.LocalTime

/** The switch is on only if the phone really lets the notification through. */
@Composable
fun ReminderSection(config: ReminderConfig, onChange: (ReminderConfig) -> Unit) {
    val context = LocalContext.current
    val notifications = remember { NotificationManagerCompat.from(context) }
    var allowed by remember { mutableStateOf(notifications.areNotificationsEnabled()) }
    var refused by rememberSaveable { mutableStateOf(false) }
    var pickingTime by rememberSaveable { mutableStateOf(false) }

    // The permission can change in the system settings while we are away.
    LifecycleResumeEffect(Unit) {
        allowed = notifications.areNotificationsEnabled()
        onPauseOrDispose {}
    }
    val askPermission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        allowed = granted
        refused = !granted
        if (granted) onChange(config.copy(enabled = true))
    }
    val isOn = config.enabled && allowed

    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .toggleable(value = isOn, role = Role.Switch) { on ->
                when {
                    !on -> onChange(config.copy(enabled = false))
                    allowed -> onChange(config.copy(enabled = true))
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU ->
                        askPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
                    else -> refused = true
                }
            },
    ) {
        Text(
            stringResource(R.string.reminder_switch),
            style = MaterialTheme.typography.bodyLarge,
            modifier = Modifier.weight(1f),
        )
        Switch(checked = isOn, onCheckedChange = null)
    }

    if (isOn) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.fillMaxWidth().clickable { pickingTime = true }.heightIn(min = 48.dp),
        ) {
            Text(
                stringResource(R.string.reminder_time),
                style = MaterialTheme.typography.bodyLarge,
                modifier = Modifier.weight(1f),
            )
            Text(
                config.time.toString(),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.primary,
            )
        }
        if (BuildConfig.TRYOUT) SampleButton(config)
    } else if (!allowed && (refused || config.enabled)) {
        Text(stringResource(R.string.reminder_blocked), style = MaterialTheme.typography.bodyMedium)
        TextButton(
            onClick = {
                context.startActivity(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName),
                )
            },
            contentPadding = PaddingValues(0.dp),
        ) { Text(stringResource(R.string.open_phone_settings)) }
    }

    if (pickingTime) {
        TimeDialog(
            time = config.time,
            onDismiss = { pickingTime = false },
            onPick = {
                pickingTime = false
                onChange(config.copy(time = it))
            },
        )
    }
}

@Composable
private fun SampleButton(config: ReminderConfig) {
    val context = LocalContext.current
    var note by remember(config) { mutableStateOf<String?>(null) }
    TextButton(
        onClick = {
            val reminders = (context.applicationContext as GunoiApp).reminders
            reminders.startSamples()
            note = listOfNotNull(
                context.getString(R.string.reminder_sample_sent),
                reminders.next()?.at?.let {
                    context.getString(R.string.reminder_sample_next, it.toLocalDate().text(context), it.toLocalTime())
                },
            ).joinToString("\n")
        },
        contentPadding = PaddingValues(0.dp),
    ) { Text(stringResource(R.string.reminder_sample)) }
    note?.let { Text(it, style = MaterialTheme.typography.bodyMedium) }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun TimeDialog(time: LocalTime, onDismiss: () -> Unit, onPick: (LocalTime) -> Unit) {
    val state = rememberTimePickerState(time.hour, time.minute, is24Hour = true)
    AlertDialog(
        onDismissRequest = onDismiss,
        confirmButton = {
            TextButton(onClick = { onPick(LocalTime.of(state.hour, state.minute)) }) {
                Text(stringResource(R.string.ok))
            }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text(stringResource(R.string.cancel)) } },
        text = { TimePicker(state) },
    )
}
