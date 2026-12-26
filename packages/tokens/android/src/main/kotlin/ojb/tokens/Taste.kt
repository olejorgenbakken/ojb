package ojb.tokens

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.colorResource
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.sp

/** Goes directly inside `setContent`. The taste check requires it. */
@Composable
fun OjbTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = greyscale(), typography = InstrumentSans, content = content)
}

/** Air as a ratio of the body size: `Modifier.padding(Space.Md.dp)`. form-space-motion.md */
enum class Space(private val em: Float) {
    Xs2(0.25f),
    Xs(0.5f),
    Sm(0.75f),
    Md(1.25f),
    Lg(2f),
    Xl(3.25f),
    ;

    val dp: Dp
        @Composable get() =
            with(LocalDensity.current) { (MaterialTheme.typography.bodyLarge.fontSize * em).toDp() }
}

/** Every role, because one left out falls back to Material's purple. */
@Composable
private fun greyscale(): ColorScheme {
    val bg = colorResource(R.color.bg)
    val fg = colorResource(R.color.fg)
    val muted = colorResource(R.color.fg_muted)
    val surface = colorResource(R.color.surface)
    val surface2 = colorResource(R.color.surface_2)
    val danger = colorResource(R.color.danger)
    val base = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme()

    return base.copy(
        primary = fg,
        onPrimary = bg,
        primaryContainer = surface2,
        onPrimaryContainer = fg,
        inversePrimary = bg,
        secondary = fg,
        onSecondary = bg,
        secondaryContainer = surface2,
        onSecondaryContainer = fg,
        tertiary = fg,
        onTertiary = bg,
        tertiaryContainer = surface2,
        onTertiaryContainer = fg,
        background = bg,
        onBackground = fg,
        surface = bg,
        onSurface = fg,
        surfaceVariant = surface2,
        onSurfaceVariant = muted,
        surfaceTint = bg,
        inverseSurface = fg,
        inverseOnSurface = bg,
        error = danger,
        onError = bg,
        // Red is text and icons only, so its container is grey. colour.md
        errorContainer = surface2,
        onErrorContainer = danger,
        outline = colorResource(R.color.line_field),
        outlineVariant = colorResource(R.color.line),
        surfaceBright = bg,
        surfaceDim = surface2,
        surfaceContainerLowest = bg,
        surfaceContainerLow = surface,
        surfaceContainer = surface,
        surfaceContainerHigh = surface2,
        surfaceContainerHighest = surface2,
        primaryFixed = surface2,
        primaryFixedDim = surface2,
        onPrimaryFixed = fg,
        onPrimaryFixedVariant = muted,
        secondaryFixed = surface2,
        secondaryFixedDim = surface2,
        onSecondaryFixed = fg,
        onSecondaryFixedVariant = muted,
        tertiaryFixed = surface2,
        tertiaryFixedDim = surface2,
        onTertiaryFixed = fg,
        onTertiaryFixedVariant = muted,
    )
}

private val Regular = FontWeight.Normal
private val Emphasis = FontWeight(540)

private val Family =
    FontFamily(
        listOf(Regular, Emphasis).map {
            Font(
                R.font.instrument_sans,
                weight = it,
                variationSettings = FontVariation.Settings(FontVariation.weight(it.weight)),
            )
        },
    )

/** Material's fifteen roles on the five sizes, each one a size Material already has. */
private val InstrumentSans = run {
    val material = Typography()
    fun TextStyle.set(weight: FontWeight, leading: Float) =
        copy(
            fontFamily = Family,
            fontWeight = weight,
            lineHeight = fontSize * leading,
            letterSpacing = 0.sp,
        )

    val xl = material.headlineLarge.set(Emphasis, 1.15f)
    val lg = material.titleLarge.set(Emphasis, 1.15f)
    val base = material.bodyLarge.set(Regular, 1.6f)
    val sm = material.bodyMedium.set(Regular, 1.6f)
    val xs = material.bodySmall.set(Regular, 1.6f)

    Typography(
        displayLarge = xl,
        displayMedium = xl,
        displaySmall = xl,
        headlineLarge = xl,
        headlineMedium = lg,
        headlineSmall = lg,
        titleLarge = lg,
        titleMedium = base.copy(fontWeight = Emphasis),
        titleSmall = sm.copy(fontWeight = Emphasis),
        bodyLarge = base,
        bodyMedium = sm,
        bodySmall = xs,
        labelLarge = sm.copy(fontWeight = Emphasis),
        labelMedium = xs.copy(fontWeight = Emphasis),
        labelSmall = xs,
    )
}
