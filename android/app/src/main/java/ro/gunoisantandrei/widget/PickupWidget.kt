package ro.gunoisantandrei.widget

import android.content.Context
import android.content.res.Configuration
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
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

    override val sizeMode = SizeMode.Responsive(setOf(SMALL, ROW, WIDE, TALL, SQUARE, LARGE, BIG, FULL))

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
        val SQUARE = DpSize(140.dp, 150.dp)
        val LARGE = DpSize(210.dp, 110.dp)

        /** With a heading; [FULL] also has room for the container. */
        val BIG = DpSize(230.dp, 150.dp)
        val FULL = DpSize(310.dp, 150.dp)
    }
}

@Composable
private fun Content(context: Context, pickups: List<Pair<LocalDate, WasteType>>, yearWithoutData: Int) {
    val size = LocalSize.current
    val roomy = size.height >= PickupWidget.BIG.height
    val frame = GlanceModifier
        .fillMaxSize()
        .appWidgetBackground()
        .background(ImageProvider(R.drawable.widget_background))
        .padding(horizontal = if (roomy) 18.dp else 12.dp, vertical = if (roomy) 12.dp else 6.dp)
        .clickable(actionStartActivity<MainActivity>())

    if (pickups.isEmpty()) {
        Column(frame, verticalAlignment = Alignment.CenterVertically) {
            Text(
                context.getString(R.string.no_data_title, yearWithoutData),
                style = textStyle(15.sp, FontWeight.Bold),
                maxLines = 3,
            )
            if (roomy) {
                Text(
                    context.getString(R.string.no_data_body),
                    style = textStyle(13.sp),
                    maxLines = 4,
                    modifier = GlanceModifier.padding(top = 4.dp),
                )
            }
        }
        return
    }
    if (size == PickupWidget.WIDE) {
        Row(frame, verticalAlignment = Alignment.CenterVertically) {
            pickups.take(2).forEach { (date, type) ->
                Pickup(date.shortText(context), context.getString(type.look.name), type, GlanceModifier.defaultWeight())
            }
        }
        return
    }

    val narrow = size.width < PickupWidget.ROW.width
    val heading = size == PickupWidget.BIG || size == PickupWidget.FULL
    Column(frame, verticalAlignment = Alignment.CenterVertically) {
        if (heading) {
            Text(
                context.getString(R.string.next_pickup),
                style = textStyle(13.sp),
                maxLines = 1,
                modifier = GlanceModifier.padding(bottom = 4.dp),
            )
        }
        pickups.take(if (size.height < PickupWidget.TALL.height) 1 else 2).forEach { (date, type) ->
            val name = context.getString(type.look.name)
            Pickup(
                title = if (narrow) date.shortText(context) else date.text(context),
                text = if (size == PickupWidget.FULL) "$name, ${context.getString(type.look.container)}" else name,
                type = type,
                modifier = GlanceModifier.fillMaxWidth().padding(vertical = 5.dp),
                iconSize = if (heading) 46.dp else 40.dp,
                fontSize = if (heading) 17.sp else 15.sp,
                textLines = if (size == PickupWidget.SQUARE) 2 else 1,
            )
        }
    }
}

@Composable
private fun Pickup(
    title: String,
    text: String,
    type: WasteType,
    modifier: GlanceModifier,
    iconSize: Dp = 40.dp,
    fontSize: TextUnit = 15.sp,
    textLines: Int = 1,
) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        Image(ImageProvider(type.look.tile), contentDescription = null, modifier = GlanceModifier.size(iconSize))
        Spacer(GlanceModifier.width(12.dp))
        Column {
            Text(title, style = textStyle(fontSize, FontWeight.Bold), maxLines = 1)
            Text(text, style = textStyle((fontSize.value - 2).sp), maxLines = textLines)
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
