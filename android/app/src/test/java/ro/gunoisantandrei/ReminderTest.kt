package ro.gunoisantandrei

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import ro.gunoisantandrei.data.parseCalendar
import ro.gunoisantandrei.domain.nextReminder
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime

class ReminderTest {

    private val calendar = parseCalendar(naptarJson)

    /** "when it rings -> which pickup it is about" */
    private fun next(now: String, reminded: String? = null, time: String = "19:00") =
        calendar.nextReminder(LocalDateTime.parse(now), LocalTime.parse(time), reminded?.let(LocalDate::parse))
            ?.let { "${it.at} -> ${it.day.date}" }

    @Test fun ringsTheEveningBefore() =
        assertEquals("2027-01-05T19:00 -> 2027-01-06", next("2027-01-02T10:00"))

    @Test fun movesOnOnlyAfterItHasRung() {
        assertEquals("2027-01-05T19:00 -> 2027-01-06", next("2027-01-05T19:10"))
        assertEquals("2027-01-06T19:00 -> 2027-01-07", next("2027-01-05T19:10", reminded = "2027-01-06"))
        assertEquals("2027-01-12T19:00 -> 2027-01-13", next("2027-01-06T19:20", reminded = "2027-01-07"))
    }

    @Test fun onThePickupDayItIsTooLate() =
        assertEquals("2027-01-06T19:00 -> 2027-01-07", next("2027-01-06T06:00"))

    @Test fun followsTheChosenTime() =
        assertEquals("2027-01-05T21:30 -> 2027-01-06", next("2027-01-02T10:00", time = "21:30"))

    @Test fun anOldMarkDoesNotHoldItBack() =
        assertEquals("2027-06-08T19:00 -> 2027-06-09", next("2027-06-04T10:00", reminded = "2027-01-07"))

    @Test fun staysSilentWhenNothingIsKnown() {
        assertEquals("2027-12-29T19:00 -> 2027-12-30", next("2027-12-29T10:00", reminded = "2027-12-29"))
        assertNull(next("2027-12-29T19:30", reminded = "2027-12-30"))
        assertNull(next("2027-12-31T10:00"))
    }
}
