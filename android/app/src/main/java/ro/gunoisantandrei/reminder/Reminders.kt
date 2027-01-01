package ro.gunoisantandrei.reminder

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import ro.gunoisantandrei.MainActivity
import ro.gunoisantandrei.R
import ro.gunoisantandrei.data.CalendarStore
import ro.gunoisantandrei.domain.PickupDay
import ro.gunoisantandrei.domain.SANTANDREI
import ro.gunoisantandrei.domain.nextReminder
import ro.gunoisantandrei.ui.look
import ro.gunoisantandrei.ui.text
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZonedDateTime

/** Plans and shows the "evening before" notifications. One alarm is set at a time, always for the next pickup. */
class Reminders(
    private val context: Context,
    private val store: CalendarStore,
    private val prefs: ReminderPrefs,
) {
    /**
     * Sets, moves or cancels the alarm; safe to call any time. Android may deliver it up to about an hour
     * late to save battery. In exchange no exact alarm permission is needed.
     */
    fun schedule() {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val config = prefs.config.value
        val reminder = store.calendar.value
            .nextReminder(LocalDateTime.now(SANTANDREI), config.time, prefs.remindedUntil)
        if (!config.enabled || reminder == null) {
            alarms.cancel(alarmIntent(null))
            return
        }
        alarms.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            reminder.at.atZone(SANTANDREI).toInstant().toEpochMilli(),
            alarmIntent(reminder.day.date),
        )
    }

    /** Called when the alarm for the pickup on [date] rings. */
    fun ring(date: LocalDate) {
        // The calendar may have changed since the alarm was set, and a phone can be off for days.
        val types = store.calendar.value.typesOn(date)
        if (!prefs.config.value.enabled || types.isEmpty() || date < LocalDate.now(SANTANDREI)) return
        if (prefs.remindedUntil?.let { it >= date } == true) return
        prefs.remindedUntil = date

        val localized = ContextCompat.getContextForLanguage(context)
        createChannel(localized)
        show(PICKUP_ID, pickupNotification(localized, PickupDay(date, types)))
        if (store.calendar.value.days.last().date == date) show(NO_DATA_ID, noDataNotification(localized, date.year + 1))
    }

    private fun alarmIntent(date: LocalDate?): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java).setAction(ReminderReceiver.ACTION_RING)
        if (date != null) intent.putExtra(ReminderReceiver.EXTRA_DAY, date.toEpochDay())
        return PendingIntent.getBroadcast(
            context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun createChannel(localized: Context) {
        NotificationManagerCompat.from(context).createNotificationChannel(
            NotificationChannelCompat.Builder(CHANNEL, NotificationManagerCompat.IMPORTANCE_DEFAULT)
                .setName(localized.getString(R.string.reminder))
                .build(),
        )
    }

    /** Says the date, never "tomorrow": the notification may still be there the next morning. */
    private fun pickupNotification(localized: Context, day: PickupDay): Notification {
        val endOfDay = day.date.plusDays(1).atStartOfDay(SANTANDREI)
        return builder(localized)
            .setContentTitle(day.types.joinToString { localized.getString(it.look.name) })
            .setContentText(
                "${day.date.text(localized)} · ${day.types.joinToString { localized.getString(it.look.container) }}",
            )
            .setTimeoutAfter(Duration.between(ZonedDateTime.now(SANTANDREI), endOfDay).toMillis())
            .build()
    }

    private fun noDataNotification(localized: Context, year: Int): Notification {
        val body = localized.getString(R.string.no_data_body)
        return builder(localized)
            .setContentTitle(localized.getString(R.string.no_data_title, year))
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .build()
    }

    private fun builder(localized: Context): NotificationCompat.Builder {
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(localized, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(ContextCompat.getColor(context, R.color.accent))
            .setContentIntent(open)
            .setAutoCancel(true)
    }

    private fun show(id: Int, notification: Notification) {
        val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        if (allowed) NotificationManagerCompat.from(context).notify(id, notification)
    }

    private companion object {
        const val CHANNEL = "pickup"
        const val PICKUP_ID = 1
        const val NO_DATA_ID = 2
    }
}
