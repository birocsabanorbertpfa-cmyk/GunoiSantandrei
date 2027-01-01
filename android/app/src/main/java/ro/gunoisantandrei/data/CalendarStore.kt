package ro.gunoisantandrei.data

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import ro.gunoisantandrei.domain.PickupCalendar
import java.io.File

/**
 * Holds the calendar in use: the last good download, or the one bundled in the app.
 *
 * @param saved where the last good download is kept
 * @param bundled content of the naptar.json shipped with this app version
 */
class CalendarStore(private val saved: File, bundled: String) {

    private val _calendar = MutableStateFlow(newest(parseCalendar(bundled), readSaved()))
    val calendar: StateFlow<PickupCalendar> = _calendar.asStateFlow()

    /** Takes over a downloaded file if it is valid and not older. Returns whether it was accepted. */
    @Synchronized
    fun offer(text: String): Boolean {
        val candidate = parseOrNull(text) ?: return false
        val current = _calendar.value
        if (candidate.revision < current.revision) return false
        if (!candidate.years.containsAll(current.years)) return false

        // Write aside then rename, so a crash cannot leave half a file behind.
        val temp = File(saved.path + ".tmp")
        temp.writeText(text)
        if (!temp.renameTo(saved)) {
            saved.writeText(text)
            temp.delete()
        }
        _calendar.value = candidate
        return true
    }

    private fun readSaved(): PickupCalendar? =
        if (saved.exists()) parseOrNull(saved.readText()) else null

    private fun newest(bundled: PickupCalendar, saved: PickupCalendar?): PickupCalendar =
        if (saved != null && saved.revision >= bundled.revision) saved else bundled

    private fun parseOrNull(text: String): PickupCalendar? =
        try {
            parseCalendar(text)
        } catch (_: IllegalArgumentException) {
            null
        }
}
