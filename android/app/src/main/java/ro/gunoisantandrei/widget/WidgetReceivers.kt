package ro.gunoisantandrei.widget

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/** Called by Android when a widget is placed, resized or removed. */
class PickupWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = PickupWidget()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        // Glance draws the widget itself; this plans its midnight redraw.
        CoroutineScope(Dispatchers.Default).launch { WidgetUpdater.refresh(context.applicationContext) }
    }
}

/** Redraws the widget at midnight and after everything that can make it stale: reboot, update, clock, language. */
class WidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        CoroutineScope(Dispatchers.Default).launch {
            try {
                WidgetUpdater.refresh(context.applicationContext)
            } finally {
                pending.finish()
            }
        }
    }

    companion object {
        const val ACTION_MIDNIGHT = "ro.gunoisantandrei.MIDNIGHT"
    }
}
