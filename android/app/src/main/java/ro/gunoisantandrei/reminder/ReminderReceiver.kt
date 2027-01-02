package ro.gunoisantandrei.reminder

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import ro.gunoisantandrei.BuildConfig
import ro.gunoisantandrei.GunoiApp
import java.time.LocalDate

/** Rings the alarm, and sets it again after everything that clears or shifts it: reboot, app update, clock change. */
class ReminderReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val reminders = (context.applicationContext as GunoiApp).reminders
        if (intent.action == ACTION_RING && intent.hasExtra(EXTRA_DAY)) {
            reminders.ring(LocalDate.ofEpochDay(intent.getLongExtra(EXTRA_DAY, 0)))
        }
        if (BuildConfig.TRYOUT && intent.action == ACTION_SAMPLE) reminders.ringSample()
        reminders.schedule()
    }

    companion object {
        const val ACTION_RING = "ro.gunoisantandrei.RING"
        const val ACTION_SAMPLE = "ro.gunoisantandrei.SAMPLE"
        const val EXTRA_DAY = "day"
    }
}
