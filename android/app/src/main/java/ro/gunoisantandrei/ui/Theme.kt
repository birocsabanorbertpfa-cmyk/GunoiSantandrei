package ro.gunoisantandrei.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.res.colorResource
import ro.gunoisantandrei.R

/**
 * Colors live in res/values and res/values-night, so the app, the icons and the widget share them
 * and dark mode is picked by the system.
 */
@Composable
fun GunoiTheme(content: @Composable () -> Unit) {
    val base = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme()
    MaterialTheme(
        colorScheme = base.copy(
            primary = colorResource(R.color.accent),
            onPrimary = colorResource(R.color.on_accent),
            primaryContainer = colorResource(R.color.hero),
            onPrimaryContainer = colorResource(R.color.on_hero),
            secondaryContainer = colorResource(R.color.hero),
            onSecondaryContainer = colorResource(R.color.on_hero),
            background = colorResource(R.color.background),
            onBackground = colorResource(R.color.text),
            surface = colorResource(R.color.surface),
            onSurface = colorResource(R.color.text),
            // Dialogs, the time picker and the switch track use these.
            surfaceContainerHigh = colorResource(R.color.surface),
            surfaceContainerHighest = colorResource(R.color.line),
            tertiaryContainer = colorResource(R.color.hero),
            onTertiaryContainer = colorResource(R.color.on_hero),
            onSurfaceVariant = colorResource(R.color.text_soft),
            outline = colorResource(R.color.text_soft),
            outlineVariant = colorResource(R.color.line),
        ),
        content = content,
    )
}
