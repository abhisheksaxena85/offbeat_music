import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';
import 'sleeve_shape.dart';

/// Dark and light [ThemeData] built from the Lamplight tokens (ADR-007:
/// `ColorScheme` plus the [OffbeatColors] extension).
abstract final class OffbeatTheme {
  /// The default theme.
  static final ThemeData dark = _build(OffbeatColors.dark, Brightness.dark);

  static final ThemeData light = _build(OffbeatColors.light, Brightness.light);

  /// `bg` of "True black background" (S-61; `design-direction.md` §2.1:
  /// `#000000`, other surfaces unchanged).
  static const Color trueBlackBg = Color(0xFF000000);

  /// The dark theme with the person's Appearance settings (WI-039): `bg`
  /// black with [trueBlack], sleeves [sleeveScale] times the §4 radii
  /// ([OffbeatSleeveShape]). The defaults give [dark].
  static ThemeData darkWith({bool trueBlack = false, double sleeveScale = 1}) {
    if (!trueBlack && sleeveScale == 1) return dark;
    final colors = trueBlack
        ? OffbeatColors.dark.copyWith(bg: trueBlackBg)
        : OffbeatColors.dark;
    return _build(colors, Brightness.dark, sleeveScale: sleeveScale);
  }

  /// The light theme with the sleeve corners setting (true black is a dark
  /// theme option only). The default gives [light].
  static ThemeData lightWith({double sleeveScale = 1}) => sleeveScale == 1
      ? light
      : _build(OffbeatColors.light, Brightness.light, sleeveScale: sleeveScale);

  /// The [ColorScheme] for [c]. `primary` is the accent as a foreground
  /// (brass until WI-016 supplies the artwork accent). Every foreground /
  /// background pair below is a pair checked in `design-direction.md` §9.
  static ColorScheme colorSchemeFor(OffbeatColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ColorScheme(
      brightness: brightness,
      primary: c.brass,
      // Dark: on-accent ink on brass. Light: Bone on Brass deep.
      onPrimary: isDark ? c.onAccent : c.bg,
      secondary: c.accentFill,
      onSecondary: c.onAccent,
      error: c.danger,
      onError: c.bg,
      surface: c.bg,
      onSurface: c.text1,
      onSurfaceVariant: c.text2,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.surface1,
      surfaceContainer: c.surface1,
      surfaceContainerHigh: c.surface2,
      surfaceContainerHighest: c.surface3,
      outline: c.line,
      outlineVariant: c.line,
      scrim: c.scrim,
      // No drop shadows on dark (§4); Ink on light.
      shadow: isDark ? const Color(0xFF000000) : c.text1,
      // Light: Bone label on an Ink fill; dark: the same pair reversed.
      inverseSurface: c.text1,
      onInverseSurface: c.bg,
      // Surfaces are flat tokens; Material's tint would shift them.
      surfaceTint: const Color(0x00000000),
    );
  }

  static ThemeData _build(
    OffbeatColors c,
    Brightness brightness, {
    double sleeveScale = 1,
  }) {
    return ThemeData(
      brightness: brightness,
      colorScheme: colorSchemeFor(c, brightness),
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.line,
      fontFamily: OffbeatType.fontFamily,
      textTheme: OffbeatType.textTheme.apply(
        bodyColor: c.text1,
        displayColor: c.text1,
      ),
      extensions: [
        c,
        OffbeatSleeveShape(scale: sleeveScale),
      ],
    );
  }
}
