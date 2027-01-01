package ro.gunoisantandrei.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import androidx.glance.appwidget.updateAll
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import ro.gunoisantandrei.domain.SANTANDREI
import java.time.Duration
import java.time.LocalDate

object WidgetUpdater {
    private val _refreshes = MutableStateFlow(0)
    val refreshes: StateFlow<Int> = _refreshes.asStateFlow()

    /** Redraws every placed widget and plans the next redraw for midnight. Does nothing without widgets. */
    suspend fun refresh(context: Context) {
        if (!isPlaced(context)) return
        _refreshes.update { it + 1 }
        PickupWidget().updateAll(context)
        scheduleMidnight(context)
    }

    private fun isPlaced(context: Context): Boolean =
        AppWidgetManager.getInstance(context).getAppWidgetIds(component(context)).isNotEmpty()

    /** Does not wake a sleeping phone: the alarm then rings as soon as somebody looks at it. */
    private fun scheduleMidnight(context: Context) {
        val midnight = LocalDate.now(SANTANDREI).plusDays(1).atStartOfDay(SANTANDREI).toInstant().toEpochMilli()
        val intent = Intent(context, WidgetRefreshReceiver::class.java).setAction(WidgetRefreshReceiver.ACTION_MIDNIGHT)
        context.getSystemService(AlarmManager::class.java).setWindow(
            AlarmManager.RTC,
            midnight,
            Duration.ofMinutes(10).toMillis(),
            PendingIntent.getBroadcast(
                context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            ),
        )
    }

    /** Some launchers cannot place a widget on request; then the button is not offered. */
    fun canPin(context: Context): Boolean = AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported

    /** Asks the launcher to put the widget on the home screen; the launcher shows its own confirmation. */
    fun pin(context: Context) {
        AppWidgetManager.getInstance(context).requestPinAppWidget(component(context), null, null)
    }

    private fun component(context: Context) = ComponentName(context, PickupWidgetReceiver::class.java)
}
