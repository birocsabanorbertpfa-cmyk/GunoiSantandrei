package ro.gunoisantandrei.domain

import java.time.LocalDate
import java.time.YearMonth
import java.time.ZoneId

/** Pickups happen in Sântandrei, so "today" is always the local day there, wherever the phone is. */
val SANTANDREI: ZoneId = ZoneId.of("Europe/Bucharest")

/** [key] is the name used in naptar.json. */
enum class WasteType(val key: String) {
    PLASTIC("plastic"),
    PAPER("paper"),
    GLASS("glass"),
    TEXTILE("textile"),
    RESIDUAL("residual"),
}

data class PickupDay(val date: LocalDate, val types: List<WasteType>)

/**
 * Something outside the yearly calendar, like a green waste campaign. Shown [from]..[until], both included.
 * [title] and [text] are by language code; every language in [NOTICE_LANGUAGES] is there.
 */
data class Notice(
    val from: LocalDate,
    val until: LocalDate,
    val title: Map<String, String>,
    val text: Map<String, String>,
    val link: String?,
)

val NOTICE_LANGUAGES = setOf("ro", "hu")

/**
 * Known pickup days. Only dates from the official calendar are in here, nothing is ever computed:
 * outside [years] the answer is "no data", never a guess.
 *
 * @param sources official calendar link for each known year
 */
class PickupCalendar(
    val revision: Int,
    val sources: Map<Int, String>,
    days: List<PickupDay>,
    private val notices: List<Notice> = emptyList(),
) {
    val days: List<PickupDay> = days.sortedBy { it.date }
    private val byDate = this.days.associateBy { it.date }

    val years: Set<Int> get() = sources.keys
    val firstMonth: YearMonth = YearMonth.of(sources.keys.min(), 1)
    val lastMonth: YearMonth = YearMonth.of(sources.keys.max(), 12)

    fun hasDataFor(date: LocalDate): Boolean = date.year in years

    fun typesOn(date: LocalDate): List<WasteType> = byDate[date]?.types.orEmpty()

    fun noticesOn(today: LocalDate): List<Notice> =
        notices.filter { today in it.from..it.until }.sortedBy { it.from }

    /** The next pickup day from [today] on, plus the day right after it (usually Wednesday + Thursday). */
    fun next(today: LocalDate): List<PickupDay> {
        val first = days.firstOrNull { it.date >= today } ?: return emptyList()
        return listOfNotNull(first, byDate[first.date.plusDays(1)])
    }
}

/** Days of the month in Monday-first weeks; null pads the days of the neighbouring months. */
fun YearMonth.weeks(): List<List<LocalDate?>> {
    val padding = List<LocalDate?>(atDay(1).dayOfWeek.value - 1) { null }
    val cells = padding + (1..lengthOfMonth()).map { atDay(it) }
    return cells.chunked(7).map { week -> week + List(7 - week.size) { null } }
}
