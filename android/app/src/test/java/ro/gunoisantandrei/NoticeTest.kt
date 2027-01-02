package ro.gunoisantandrei

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import ro.gunoisantandrei.data.parseCalendar
import java.time.LocalDate

class NoticeTest {

    private val campaign = """{
        "from": "2027-04-01", "until": "2027-04-14",
        "title": { "ro": "Deșeuri vegetale", "hu": "Zöldhulladék" },
        "text": { "ro": "Pe străzi.", "hu": "Utcánként." },
        "link": "https://example.org/lista.pdf"
    }"""

    private fun calendar(vararg notices: String) =
        parseCalendar(naptarJson.replaceFirst("{", "{ \"notices\": [${notices.joinToString()}],"))

    private fun titles(date: String, vararg notices: String) =
        calendar(*notices).noticesOn(LocalDate.parse(date)).map { it.title["hu"] }

    @Test fun showsOnlyInItsTime() {
        assertEquals(emptyList<String>(), titles("2027-03-31", campaign))
        assertEquals(listOf("Zöldhulladék"), titles("2027-04-01", campaign))
        assertEquals(listOf("Zöldhulladék"), titles("2027-04-14", campaign))
        assertEquals(emptyList<String>(), titles("2027-04-15", campaign))
    }

    @Test fun severalCanRunTogetherEarliestFirst() {
        val earlier = campaign.replace("2027-04-01", "2027-03-20").replace("Zöldhulladék", "Lomtalanítás")
        assertEquals(listOf("Lomtalanítás", "Zöldhulladék"), titles("2027-04-02", campaign, earlier))
    }

    @Test fun linkIsOptional() {
        val noLink = campaign.replace(Regex(",\\s*\"link\".*"), "")
        assertEquals(listOf("Zöldhulladék"), titles("2027-04-01", noLink))
    }

    @Test fun refusesBrokenNotices() {
        listOf(
            campaign.replace("2027-04-14", "2027-03-14"),
            campaign.replace("2027-04-14", "2027-04-31"),
            campaign.replace(", \"hu\": \"Utcánként.\"", ""),
            campaign.replace("Pe străzi.", " "),
            campaign.replace("https://", "http://"),
            campaign.replace("\"until\"", "\"to\""),
        ).forEach { broken ->
            check(broken != campaign)
            assertThrows(IllegalArgumentException::class.java) { calendar(broken) }
        }
    }
}
