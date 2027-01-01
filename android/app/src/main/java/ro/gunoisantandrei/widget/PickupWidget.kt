package ro.gunoisantandrei.widget

import android.content.Context
import android.content.res.Configuration
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.actionStartActivity
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import ro.gunoisantandrei.GunoiApp
import ro.gunoisantandrei.MainActivity
import ro.gunoisantandrei.R
import ro.gunoisantandrei.domain.SANTANDREI
import ro.gunoisantandrei.domain.WasteType
import ro.gunoisantandrei.ui.look
import ro.gunoisantandrei.ui.shortText
import ro.gunoisantandrei.ui.text
import java.time.LocalDate

/**
 * The next pickup on the home screen. It always shows the weekday and the date, never "tomorrow":
 * Android may redraw it late, and a date stays true even then.
 */
class PickupWidget : GlanceAppWidget() {

    override val sizeMode = SizeMode.Responsive(setOf(SMALL, ROW, WIDE, TALL, LARGE, BIG))

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val store = (context.applicationContext as GunoiApp).store
        provideContent {
            // Glance keeps this alive for a while and does not run provideGlance again on every update,
            // so everything that can change is read in here, again after each refresh.
            val refresh by WidgetUpdater.refreshes.collectAsState()
            val calendar by store.calendar.collectAsState()
            val localized = remember(refresh) { ContextCompat.getContextForLanguage(context) }
            val today = remember(refresh) { LocalDate.now(SANTANDREI) }

            val pickups = calendar.next(today).flatMap { day -> day.types.map { day.date to it } }
            Content(localized, pickups, yearWithoutData = today.plusDays(7).year)
        }
    }

    companion object {
        val SMALL = DpSize(110.dp, 48.dp)
        val ROW = DpSize(210.dp, 48.dp)
        val WIDE = DpSize(310.dp, 48.dp)
        val TALL = DpSize(110.dp, 110.dp)
        val LARGE = DpSize(210.dp, 110.dp)
        val BIG = DpSize(230.dp, 170.dp)
    }
}

@Composable
private fun Content(context: Context, pickups: List<Pair<LocalDate, WasteType>>, yearWithoutData: Int) {
    val size = LocalSize.current
    val frame = GlanceModifier
        .fillMaxSize()
        .appWidgetBackground()
        .background(ImageProvider(R.drawable.widget_background))
        .padding(horizontal = 12.dp, vertical = 6.dp)
        .clickable(actionStartActivity<MainActivity>())

    when {
        pickups.isEmpty() -> Column(frame, verticalAlignment = Alignment.CenterVertically) {
            Text(context.getString(R.string.no_data_title, yearWithoutData), style = textStyle(15.sp, FontWeight.Bold), maxLines = 3)
        }

        size == PickupWidget.WIDE -> Row(frame, verticalAlignment = Alignment.CenterVertically) {
            pickups.take(2).forEach { (date, type) ->
                Pickup(context, date.shortText(context), type, GlanceModifier.defaultWeight())
            }
        }

        else -> Column(frame, verticalAlignment = Alignment.CenterVertically) {
            val big = size == PickupWidget.BIG
            if (big) {
                Text(
                    context.getString(R.string.next_pickup),
                    style = textStyle(13.sp),
                    maxLines = 1,
                    modifier = GlanceModifier.padding(start = 4.dp, bottom = 4.dp),
                )
            }
            pickups.take(if (size == PickupWidget.SMALL || size == PickupWidget.ROW) 1 else 2).forEach { (date, type) ->
                val narrow = size == PickupWidget.SMALL || size == PickupWidget.TALL
                val title = if (narrow) date.shortText(context) else date.text(context)
                Pickup(context, title, type, GlanceModifier.fillMaxWidth().padding(vertical = 5.dp), big)
            }
        }
    }
}

@Composable
private fun Pickup(
    context: Context,
    title: String,
    type: WasteType,
    modifier: GlanceModifier,
    big: Boolean = false,
) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        Image(ImageProvider(type.look.tile), contentDescription = null, modifier = GlanceModifier.size(if (big) 52.dp else 40.dp))
        Spacer(GlanceModifier.width(10.dp))
        Column {
            Text(title, style = textStyle(if (big) 18.sp else 15.sp, FontWeight.Bold), maxLines = 1)
            Text(
                context.getString(type.look.name),
                style = textStyle(if (big) 15.sp else 13.sp),
                maxLines = 1,
            )
        }
    }
}

@Composable
private fun textStyle(size: TextUnit, weight: FontWeight = FontWeight.Normal): TextStyle {
    val context = LocalContext.current
    val color = remember { ColorProvider(day = context.onHero(night = false), night = context.onHero(night = true)) }
    return TextStyle(color = color, fontSize = size, fontWeight = weight)
}

/** Both colors go into the widget, so it follows dark mode without a redraw. */
private fun Context.onHero(night: Boolean): Color {
    val mode = if (night) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
    val config = Configuration(resources.configuration).apply {
        uiMode = (uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or mode
    }
    return Color(createConfigurationContext(config).getColor(R.color.on_hero))
}
