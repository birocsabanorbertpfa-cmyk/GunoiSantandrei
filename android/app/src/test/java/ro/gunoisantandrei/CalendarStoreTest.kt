package ro.gunoisantandrei

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import ro.gunoisantandrei.data.CalendarStore
import ro.gunoisantandrei.domain.WasteType
import java.io.File
import java.time.LocalDate

class CalendarStoreTest {

    @get:Rule val folder = TemporaryFolder()
    private lateinit var saved: File

    @Before fun setUp() {
        saved = File(folder.root, "naptar.json")
    }

    private fun store(bundled: String = naptarJson) = CalendarStore(saved, bundled)

    private fun revision(n: Int, text: String = naptarJson) =
        text.replace(Regex("\"revision\": \\d+"), "\"revision\": $n")

    /** Plastic moves from Wednesday 6 to Friday 8 January. */
    private val moved = revision(1000, naptarJson.replace("2027-01-06", "2027-01-08"))

    private fun CalendarStore.on(date: String) = calendar.value.typesOn(LocalDate.parse(date))

    @Test fun startsWithTheBundledCalendar() =
        assertEquals(listOf(WasteType.PLASTIC), store().on("2027-01-06"))

    @Test fun takesANewerCalendarAndKeepsItAfterRestart() {
        val store = store()
        assertTrue(store.offer(moved))
        listOf(store, store()).forEach {
            assertEquals(emptyList<WasteType>(), it.on("2027-01-06"))
            assertEquals(listOf(WasteType.PLASTIC), it.on("2027-01-08"))
        }
    }

    @Test fun newerAppVersionBeatsAnOldDownload() {
        store().offer(moved)
        assertEquals(1001, store(bundled = revision(1001)).calendar.value.revision)
    }

    @Test fun addsTheNextYear() {
        val year2027 = naptarJson.substringAfter("\"2027\":").substringBeforeLast("}").substringBeforeLast("}")
        // 29 February exists only in 2028, all 2027 dates are valid in 2028 too.
        val both = revision(1000, naptarJson).replace("\"years\": {", "\"years\": { \"2028\": ${year2027.replace("2027-", "2028-")},")
        val store = store()
        assertTrue(store.offer(both))
        assertEquals(setOf(2027, 2028), store.calendar.value.years)
    }

    @Test fun refusesBrokenFiles() {
        val store = store()
        listOf(
            "",
            "404: Not Found",
            "<html></html>",
            "{}",
            moved.dropLast(40),
            moved.replace("\"format\": 1", "\"format\": 2"),
            moved.replace("\"2027-02-03\"", "\"2027-02-30\""),
            moved.replace("\"2027-02-03\"", "\"2028-02-03\""),
            moved.replace("\"2027-02-03\"", "\"2027-02-17\""),
            moved.replace("\"glass\"", "\"glas\""),
            moved.replace(Regex("\"2027-12-(02|09|16|23)\",? *"), "").replace(Regex(",\\s*\"2027-12-30\""), ""),
            moved.replace("\"2027\"", "\"2028\"").replace("2027-", "2028-"),
        ).forEach { assertFalse("accepted: ${it.take(60)}", store.offer(it)) }
        assertEquals(listOf(WasteType.PLASTIC), store.on("2027-01-06"))
        assertFalse(saved.exists())
    }

    @Test fun refusesAnOlderRevision() {
        val store = store()
        store.offer(moved)
        assertFalse(store.offer(revision(999)))
    }

    @Test fun damagedSavedFileFallsBackToTheBundledOne() {
        saved.writeText("{ broken")
        assertEquals(listOf(WasteType.PLASTIC), store().on("2027-01-06"))
    }
}
