package ro.gunoisantandrei.reminder

import android.content.Context
import androidx.core.content.edit
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.time.LocalDate
import java.time.LocalTime

data class ReminderConfig(val enabled: Boolean, val time: LocalTime)

class ReminderPrefs(context: Context) {
    private val prefs = context.getSharedPreferences("reminder", Context.MODE_PRIVATE)

    private val _config = MutableStateFlow(
        ReminderConfig(
            enabled = prefs.getBoolean(ENABLED, false),
            time = LocalTime.ofSecondOfDay(prefs.getInt(TIME, DEFAULT_TIME.toSecondOfDay()).toLong()),
        ),
    )
    val config: StateFlow<ReminderConfig> = _config.asStateFlow()

    fun save(config: ReminderConfig) {
        prefs.edit {
            putBoolean(ENABLED, config.enabled)
            putInt(TIME, config.time.toSecondOfDay())
        }
        _config.value = config
    }

    /** The last pickup day a notification was given for, so none is repeated or lost. */
    var remindedUntil: LocalDate?
        get() = if (prefs.contains(REMINDED)) LocalDate.ofEpochDay(prefs.getLong(REMINDED, 0)) else null
        set(value) = prefs.edit { if (value == null) remove(REMINDED) else putLong(REMINDED, value.toEpochDay()) }

    private companion object {
        const val ENABLED = "enabled"
        const val TIME = "time"
        const val REMINDED = "reminded_until"
        val DEFAULT_TIME: LocalTime = LocalTime.of(19, 0)
    }
}
