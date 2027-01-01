package ro.gunoisantandrei

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import ro.gunoisantandrei.data.parseCalendar
import ro.gunoisantandrei.domain.WasteType
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/** Checks naptar.json against the rhythm printed on the official 2027 calendar, to catch typos. */
class CalendarDataTest {

    private val calendar = parseCalendar(naptarJson)

    private fun dates(type: WasteType): List<LocalDate> =
        calendar.days.filter { it.date.year == 2027 && type in it.types }.map { it.date }

    private fun check(type: WasteType, first: String, last: String, count: Int, everyDays: Long, on: DayOfWeek) {
        val dates = dates(type)
        assertEquals(LocalDate.parse(first), dates.first())
        assertEquals(LocalDate.parse(last), dates.last())
        assertEquals(count, dates.size)
        assertTrue(dates.all { it.dayOfWeek == on })
        dates.zipWithNext { a, b -> assertEquals("$type after $a", everyDays, ChronoUnit.DAYS.between(a, b)) }
    }

    @Test fun plastic() = check(WasteType.PLASTIC, "2027-01-06", "2027-12-22", 26, 14, DayOfWeek.WEDNESDAY)
    @Test fun paper() = check(WasteType.PAPER, "2027-01-13", "2027-12-15", 13, 28, DayOfWeek.WEDNESDAY)
    @Test fun glass() = check(WasteType.GLASS, "2027-01-27", "2027-12-29", 5, 84, DayOfWeek.WEDNESDAY)
    @Test fun textile() = check(WasteType.TEXTILE, "2027-03-24", "2027-12-01", 4, 84, DayOfWeek.WEDNESDAY)
    @Test fun residual() = check(WasteType.RESIDUAL, "2027-01-07", "2027-12-30", 52, 7, DayOfWeek.THURSDAY)

    @Test fun oneKindPerDay() = assertTrue(calendar.days.all { it.types.size == 1 })
}
