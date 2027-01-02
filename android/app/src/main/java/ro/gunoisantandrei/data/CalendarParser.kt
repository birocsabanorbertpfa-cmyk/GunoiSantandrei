package ro.gunoisantandrei.data

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import ro.gunoisantandrei.domain.NOTICE_LANGUAGES
import ro.gunoisantandrei.domain.Notice
import ro.gunoisantandrei.domain.PickupCalendar
import ro.gunoisantandrei.domain.PickupDay
import ro.gunoisantandrei.domain.WasteType
import java.time.LocalDate

@Serializable
private data class CalendarFile(
    val format: Int,
    val revision: Int,
    val years: Map<String, YearFile>,
    val notices: List<NoticeFile> = emptyList(),
)

@Serializable
private data class YearFile(val source: String, val pickups: Map<String, List<String>>)

@Serializable
private data class NoticeFile(
    val from: String,
    val until: String,
    val title: Map<String, String>,
    val text: Map<String, String>,
    val link: String? = null,
)

private val json = Json { ignoreUnknownKeys = true }

/**
 * Reads naptar.json. A broken or incomplete file throws [IllegalArgumentException],
 * so a wrong upload can never replace a good calendar.
 */
fun parseCalendar(text: String): PickupCalendar = try {
    val file = json.decodeFromString<CalendarFile>(text)
    require(file.format == 1) { "unsupported format ${file.format}" }
    require(file.years.isNotEmpty()) { "no years" }
    PickupCalendar(
        revision = file.revision,
        sources = file.years.entries.associate { (year, data) -> year.toInt() to data.source },
        days = file.years.flatMap { (year, data) -> parseYear(year.toInt(), data) },
        notices = file.notices.map(::parseNotice),
    )
} catch (e: IllegalArgumentException) {
    throw e
} catch (e: RuntimeException) {
    throw IllegalArgumentException("unreadable calendar", e)
}

private fun parseNotice(data: NoticeFile): Notice {
    val notice = Notice(LocalDate.parse(data.from), LocalDate.parse(data.until), data.title, data.text, data.link)
    require(notice.from <= notice.until) { "notice ends before it starts: ${data.from}" }
    listOf(notice.title, notice.text).forEach { texts ->
        require(NOTICE_LANGUAGES.all { !texts[it].isNullOrBlank() }) { "notice ${data.from}: missing language" }
    }
    require(data.link == null || data.link.startsWith("https://")) { "notice ${data.from}: bad link" }
    return notice
}

private fun parseYear(year: Int, data: YearFile): List<PickupDay> {
    require(data.source.startsWith("https://")) { "$year: bad source link" }
    val keys = WasteType.entries.map { it.key }.toSet()
    require(data.pickups.keys == keys) { "$year: waste types are ${data.pickups.keys}" }

    val dates = WasteType.entries.associateWith { type ->
        data.pickups.getValue(type.key).map(LocalDate::parse).also { list ->
            require(list.isNotEmpty()) { "$year: no ${type.key} dates" }
            require(list.toSet().size == list.size) { "$year: repeated ${type.key} date" }
            require(list.all { it.year == year }) { "$year: ${type.key} date in another year" }
        }
    }
    // Residual waste goes weekly, so every month must have some: catches half-finished files.
    val months = dates.getValue(WasteType.RESIDUAL).map { it.monthValue }.toSet()
    require(months.size == 12) { "$year: residual dates only in months $months" }

    return dates.flatMap { (type, list) -> list.map { it to type } }
        .groupBy({ it.first }, { it.second })
        .map { (date, types) -> PickupDay(date, types) }
}
