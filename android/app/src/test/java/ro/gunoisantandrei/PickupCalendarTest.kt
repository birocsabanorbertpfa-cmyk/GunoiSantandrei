package ro.gunoisantandrei

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import ro.gunoisantandrei.data.parseCalendar
import ro.gunoisantandrei.domain.WasteType
import ro.gunoisantandrei.domain.weeks
import java.time.LocalDate
import java.time.YearMonth

class PickupCalendarTest {

    private val calendar = parseCalendar(naptarJson)

    private fun next(today: String) =
        calendar.next(LocalDate.parse(today)).map { it.date.toString() to it.types.single() }

    @Test fun nextShowsWednesdayAndThursdayTogether() = assertEquals(
        listOf("2027-01-06" to WasteType.PLASTIC, "2027-01-07" to WasteType.RESIDUAL),
        next("2027-01-02"),
    )

    @Test fun pickupDayItselfStillCounts() {
        assertEquals("2027-01-06", next("2027-01-06").first().first)
        assertEquals(listOf("2027-01-07" to WasteType.RESIDUAL), next("2027-01-07"))
        assertEquals("2027-01-13", next("2027-01-08").first().first)
    }

    @Test fun weekWithoutWednesdayPickup() =
        assertEquals(listOf("2027-02-25" to WasteType.RESIDUAL), next("2027-02-19"))

    @Test fun nothingIsGuessedAfterTheLastKnownDay() {
        assertEquals(listOf("2027-12-30" to WasteType.RESIDUAL), next("2027-12-30"))
        assertTrue(next("2027-12-31").isEmpty())
        assertFalse(calendar.hasDataFor(LocalDate.parse("2028-01-05")))
    }

    @Test fun weeksStartOnMonday() {
        val january = YearMonth.of(2027, 1).weeks()
        assertEquals(5, january.size)
        assertTrue(january.all { it.size == 7 })
        assertNull(january[0][3])
        assertEquals(1, january[0][4]?.dayOfMonth) // 1 January 2027 is a Friday
        assertEquals(6, YearMonth.of(2027, 5).weeks().size)
        assertEquals((1..28).toList(), YearMonth.of(2027, 2).weeks().flatten().map { it?.dayOfMonth })
    }
}
