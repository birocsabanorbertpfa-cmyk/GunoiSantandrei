package ro.gunoisantandrei

import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import kotlin.math.pow

/** Every text must be readable on its background in light and dark mode (WCAG AA, 4.5:1). */
class ContrastTest {

    private fun colors(folder: String): Map<String, String> =
        Regex("<color name=\"(\\w+)\">#(\\w{6})</color>")
            .findAll(File("src/main/res/$folder/colors.xml").readText())
            .associate { it.groupValues[1] to it.groupValues[2] }

    private fun luminance(hex: String): Double {
        val (r, g, b) = hex.chunked(2).map {
            val c = it.toInt(16) / 255.0
            if (c <= 0.04045) c / 12.92 else ((c + 0.055) / 1.055).pow(2.4)
        }
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    private fun contrast(a: String, b: String): Double {
        val (dark, light) = listOf(luminance(a), luminance(b)).sorted()
        return (light + 0.05) / (dark + 0.05)
    }

    private fun check(folder: String) {
        val colors = colors(folder)
        val waste = colors.keys.filter { it.startsWith("waste_") }
        assertTrue("$folder: ${waste.size} waste colors", waste.size == 5)
        val pairs = waste.map { "on_$it" to it } + listOf(
            "text" to "background", "text" to "surface",
            "text_soft" to "background", "text_soft" to "surface",
            "accent" to "background", "accent" to "surface",
            "on_accent" to "accent", "on_hero" to "hero", "on_notice" to "notice",
            // The selected day is drawn on the line color.
            "text" to "line",
        )
        pairs.forEach { (text, back) ->
            val ratio = contrast(colors.getValue(text), colors.getValue(back))
            assertTrue("$folder: $text on $back is $ratio", ratio >= 4.5)
        }
    }

    @Test fun light() = check("values")
    @Test fun dark() = check("values-night")
}
