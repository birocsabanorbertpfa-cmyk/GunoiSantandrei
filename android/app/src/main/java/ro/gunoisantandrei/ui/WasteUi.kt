package ro.gunoisantandrei.ui

import android.content.Context
import androidx.annotation.ColorRes
import androidx.annotation.DrawableRes
import androidx.annotation.StringRes
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.colorResource
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.Dp
import ro.gunoisantandrei.R
import ro.gunoisantandrei.domain.WasteType
import java.time.LocalDate
import java.time.YearMonth
import java.time.format.DateTimeFormatter
import java.util.Locale

class WasteLook(
    @param:StringRes val name: Int,
    @param:StringRes val container: Int,
    @param:DrawableRes val icon: Int,
    /** Icon and colored tile in one drawable, for the widget. */
    @param:DrawableRes val tile: Int,
    @param:ColorRes val color: Int,
    @param:ColorRes val onColor: Int,
)

val WasteType.look: WasteLook
    get() = when (this) {
        WasteType.PLASTIC -> WasteLook(
            R.string.plastic, R.string.plastic_container, R.drawable.ic_plastic, R.drawable.tile_plastic,
            R.color.waste_plastic, R.color.on_waste_plastic,
        )
        WasteType.PAPER -> WasteLook(
            R.string.paper, R.string.paper_container, R.drawable.ic_paper, R.drawable.tile_paper,
            R.color.waste_paper, R.color.on_waste_paper,
        )
        WasteType.GLASS -> WasteLook(
            R.string.glass, R.string.glass_container, R.drawable.ic_glass, R.drawable.tile_glass,
            R.color.waste_glass, R.color.on_waste_glass,
        )
        WasteType.TEXTILE -> WasteLook(
            R.string.textile, R.string.textile_container, R.drawable.ic_textile, R.drawable.tile_textile,
            R.color.waste_textile, R.color.on_waste_textile,
        )
        WasteType.RESIDUAL -> WasteLook(
            R.string.residual, R.string.residual_container, R.drawable.ic_residual, R.drawable.tile_residual,
            R.color.waste_residual, R.color.on_waste_residual,
        )
    }

/** The colored icon of a waste type: a glyph on a rounded tile, readable on any background. */
@Composable
fun WasteTile(type: WasteType, size: Dp, modifier: Modifier = Modifier) {
    val look = type.look
    Box(
        contentAlignment = Alignment.Center,
        modifier = modifier
            .size(size)
            .background(colorResource(look.color), RoundedCornerShape(percent = 32)),
    ) {
        Image(painterResource(look.icon), contentDescription = null, modifier = Modifier.size(size * 0.62f))
    }
}

/** Locale of the strings on screen, so an English phone does not mix English day names into Romanian text. */
@Composable
fun stringsLocale(): Locale = Locale.forLanguageTag(stringResource(R.string.lang))

@Composable
fun LocalDate.text(): String = formatted(stringResource(R.string.date_pattern), stringsLocale())

/** Same text outside Compose, for notifications and the widget. */
fun LocalDate.text(context: Context): String = formatted(context, R.string.date_pattern)

/** Like "Mie, 6 ian.", for small widgets. */
fun LocalDate.shortText(context: Context): String = formatted(context, R.string.short_date_pattern)

private fun LocalDate.formatted(context: Context, @StringRes pattern: Int): String =
    formatted(context.getString(pattern), Locale.forLanguageTag(context.getString(R.string.lang)))

@Composable
fun YearMonth.text(): String {
    val locale = stringsLocale()
    return format(DateTimeFormatter.ofPattern(stringResource(R.string.month_pattern), locale)).capitalized(locale)
}

private fun LocalDate.formatted(pattern: String, locale: Locale): String =
    format(DateTimeFormatter.ofPattern(pattern, locale)).capitalized(locale)

private fun String.capitalized(locale: Locale): String =
    replaceFirstChar { if (it.isLowerCase()) it.titlecase(locale) else it.toString() }
