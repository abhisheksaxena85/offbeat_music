import 'package:flutter/material.dart';

/// The Lamplight type scale (`design-direction.md` §3): one family,
/// Bricolage Grotesque, in eight roles.
///
/// Weight is set with [TextStyle.fontWeight] only: the engine drives the
/// font's `wght` axis from it, so `copyWith(fontWeight: …)` stays correct.
/// Width (`wdth`) has no [TextStyle] field and is set as a [FontVariation].
/// Optical size (`opsz`) is set to the font size, as browsers do on their own
/// (the artboards were rendered that way); Flutter does not. A style copied
/// with a different `fontSize` keeps its original optical size.
///
/// Colour is left out: it comes from the theme's text theme or from
/// `OffbeatColors`.
abstract final class OffbeatType {
  /// Family name as declared in `pubspec.yaml`.
  static const String fontFamily = 'Bricolage Grotesque';

  /// Onboarding headline. 44 / 44, width 75, weight 800.
  static const TextStyle displayXl = TextStyle(
    fontFamily: fontFamily,
    fontSize: 44,
    height: 44 / 44,
    fontWeight: FontWeight.w800,
    letterSpacing: 44 * -0.02,
    fontVariations: [FontVariation('wdth', 75), FontVariation('opsz', 44)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Screen titles, Now Playing title. 34 / 36, width 75, weight 800.
  static const TextStyle displayL = TextStyle(
    fontFamily: fontFamily,
    fontSize: 34,
    height: 36 / 34,
    fontWeight: FontWeight.w800,
    letterSpacing: 34 * -0.015,
    fontVariations: [FontVariation('wdth', 75), FontVariation('opsz', 34)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Album and playlist titles. 26 / 28, width 75, weight 700.
  static const TextStyle displayM = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    height: 28 / 26,
    fontWeight: FontWeight.w700,
    letterSpacing: 26 * -0.01,
    fontVariations: [FontVariation('wdth', 75), FontVariation('opsz', 26)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Section headers. 20 / 24, width 85, weight 700.
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 24 / 20,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    fontVariations: [FontVariation('wdth', 85), FontVariation('opsz', 20)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Track names, primary rows. 16 / 22, width 100, weight 500.
  static const TextStyle bodyL = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    fontVariations: [FontVariation('wdth', 100), FontVariation('opsz', 16)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Secondary text. 14 / 20, width 100, weight 400.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    fontVariations: [FontVariation('wdth', 100), FontVariation('opsz', 14)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Chips, tabs, buttons. 13 / 16, width 100, weight 600.
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 16 / 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontVariations: [FontVariation('wdth', 100), FontVariation('opsz', 13)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Timestamps and badges (minimum size). 11 / 14, width 100, weight 500.
  /// Its role is times and counts, so it uses tabular figures.
  static const TextStyle micro = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    // The font's optical size starts at 12.
    fontVariations: [FontVariation('wdth', 100), FontVariation('opsz', 12)],
    fontFeatures: [FontFeature.tabularFigures()],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// The eight roles by their names in `design-direction.md` §3, in order.
  static const Map<String, TextStyle> scale = {
    'display-xl': displayXl,
    'display-l': displayL,
    'display-m': displayM,
    'title': title,
    'body-l': bodyL,
    'body': body,
    'label': label,
    'micro': micro,
  };

  /// The scale in Material's slots. Slots not listed keep Material's sizes in
  /// this family (the theme sets [fontFamily] for all of them).
  static const TextTheme textTheme = TextTheme(
    displayLarge: displayXl,
    displayMedium: displayL,
    displaySmall: displayM,
    titleLarge: title,
    bodyLarge: bodyL,
    bodyMedium: body,
    labelLarge: label,
    labelSmall: micro,
  );
}

/// Tabular figures for times and counts (`design-direction.md` §3).
extension OffbeatTextStyleFigures on TextStyle {
  /// This style with tabular (fixed-width) figures added.
  TextStyle withTabularFigures() {
    final features = fontFeatures ?? const <FontFeature>[];
    if (features.contains(const FontFeature.tabularFigures())) return this;
    return copyWith(
      fontFeatures: [...features, const FontFeature.tabularFigures()],
    );
  }
}
