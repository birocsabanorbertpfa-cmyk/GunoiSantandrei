package ro.gunoisantandrei

import android.app.Application
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch
import ro.gunoisantandrei.data.CalendarStore
import ro.gunoisantandrei.data.RefreshWorker
import ro.gunoisantandrei.reminder.ReminderPrefs
import ro.gunoisantandrei.reminder.Reminders
import ro.gunoisantandrei.widget.WidgetUpdater
import java.io.File

class GunoiApp : Application() {
    lateinit var store: CalendarStore
        private set
    lateinit var reminderPrefs: ReminderPrefs
        private set
    lateinit var reminders: Reminders
        private set

    override fun onCreate() {
        super.onCreate()
        store = CalendarStore(
            saved = File(filesDir, "naptar.json"),
            bundled = assets.open("naptar.json").bufferedReader().use { it.readText() },
        )
        reminderPrefs = ReminderPrefs(this)
        reminders = Reminders(this, store, reminderPrefs)
        // Runs at every start, then again whenever the calendar or the setting changes.
        MainScope().launch {
            combine(store.calendar, reminderPrefs.config) { _, _ -> }.collect { reminders.schedule() }
        }
        MainScope().launch { store.calendar.collect { WidgetUpdater.refresh(this@GunoiApp) } }
        RefreshWorker.schedule(this)
    }
}
