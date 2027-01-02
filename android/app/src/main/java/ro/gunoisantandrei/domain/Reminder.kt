package ro.gunoisantandrei.domain

import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime

/** A notification due [at] the evening before [day]. */
data class Reminder(val at: LocalDateTime, val day: PickupDay)

/**
 * The next reminder to give, or null when no later pickup is known.
 *
 * [Reminder.at] may already be past: the phone was off, or Android is late with the alarm. Then it is due
 * right away, as long as the pickup day has not begun. [remindedUntil] is the last pickup already announced.
 */
fun PickupCalendar.nextReminder(now: LocalDateTime, time: LocalTime, remindedUntil: LocalDate?): Reminder? =
    days.firstOrNull { it.date > now.toLocalDate() && (remindedUntil == null || it.date > remindedUntil) }
        ?.let { Reminder(at = it.date.minusDays(1).atTime(time), day = it) }

/** The next full hour to send a sample notification at, until 22:00 the same day. */
fun nextSampleHour(now: LocalDateTime): LocalDateTime? =
    (0..22).map { now.toLocalDate().atTime(it, 0) }.firstOrNull { it > now.plusMinutes(1) }
