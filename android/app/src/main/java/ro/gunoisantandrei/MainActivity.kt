package ro.gunoisantandrei

import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.appcompat.app.AppCompatActivity
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import ro.gunoisantandrei.ui.GunoiTheme
import ro.gunoisantandrei.ui.HomeScreen
import ro.gunoisantandrei.ui.OFFICIAL_PAGE
import ro.gunoisantandrei.ui.SettingsScreen
import ro.gunoisantandrei.ui.rememberToday

class MainActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        val app = application as GunoiApp
        setContent {
            val calendar by app.store.calendar.collectAsStateWithLifecycle()
            val today = rememberToday()
            var settingsOpen by rememberSaveable { mutableStateOf(false) }
            GunoiTheme {
                if (settingsOpen) {
                    val reminder by app.reminderPrefs.config.collectAsStateWithLifecycle()
                    SettingsScreen(
                        reminder = reminder,
                        onReminderChange = app.reminderPrefs::save,
                        officialCalendar = calendar.sources[today.year] ?: OFFICIAL_PAGE,
                        onBack = { settingsOpen = false },
                    )
                } else {
                    HomeScreen(calendar, today, onSettings = { settingsOpen = true })
                }
            }
        }
    }
}
