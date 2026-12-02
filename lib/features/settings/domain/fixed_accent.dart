import 'dart:ui' show Color;

import 'package:material_color_utilities/material_color_utilities.dart';

import '../../../design/accent/accent_extractor.dart'
    show AccentRules, paletteFromSeed;
import '../../../design/accent/accent_palette.dart';
import '../../../design/accent/data_tone.dart' show dataTone;

/// The colour used when the accent source is "One fixed colour" (S-61): one
/// of the four swatches drawn on `B-S61-Appearance` (owner decision
/// 2026-11-30). The picker is WI-039's.
///
/// Stored by `name`, so the names must not change.
enum FixedAccent {
  /// The default: Brass, the colour of `AccentPalette.fallback`.
  brass(Color(0xFFF2C14E)),
  periwinkle(Color(0xFFAEB8FF)),
  coral(Color(0xFFFF9F85)),
  mint(Color(0xFFA8DDB5));

  const FixedAccent(this.dark);

  /// Accent in the dark theme: the swatch as drawn. It also fills the
  /// accent buttons in both themes and carries `onAccent` ink.
  final Color dark;

  /// Accent in the light theme: the swatch's hue at HCT tone 40, chroma
  /// clamped as for artwork (`AccentRules`, WI-016), so it reads on Bone.
  /// Brass keeps the design's Brass deep `#7A5A00` (the fallback's light
  /// accent), which is that colour up to rounding (tone 40.3, hue within
  /// 1°; derived: `#785A00`), so the app has one Brass.
  Color get light {
    if (this == brass) return AccentPalette.fallback.accentLight;
    final swatch = Hct.fromInt(dark.toARGB32());
    final chroma = swatch.chroma.clamp(
      AccentRules.minChroma,
      AccentRules.maxChroma,
    );
    return Color(Hct.from(swatch.hue, chroma, AccentRules.lightTone).toInt());
  }

  /// The whole palette while this colour is the accent (WI-039): the swatch
  /// itself as drawn ([dark], [light], their data tone), with the glow made
  /// from it as from artwork. Brass is the fallback palette.
  AccentPalette get palette {
    if (this == brass) return AccentPalette.fallback;
    return paletteFromSeed(
      dark.toARGB32(),
    ).copyWith(accentDark: dark, accentLight: light, dataTone: dataTone(dark));
  }
}
