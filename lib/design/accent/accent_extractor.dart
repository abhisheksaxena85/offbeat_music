import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:material_color_utilities/material_color_utilities.dart';

import 'accent_palette.dart';
import 'data_tone.dart' as tone;

/// The numbers behind `design-direction.md` §2.2. The tones come from the
/// document; the chroma limits and the glow tone are calibrated on the
/// hand-picked mock-up colours of §2.3 (accents HCT chroma 21–47, glows
/// tone 10–19, chroma 9–31).
abstract final class AccentRules {
  /// Accent in the dark theme ("tone ≈ 80").
  static const double darkTone = 80;

  /// Accent in the light theme ("tone ≈ 40").
  static const double lightTone = 40;

  /// Glow ("tone ≤ 22"). Any hue at tone 14 keeps `text-1` above 7:1 and
  /// `text-2` above 4.5:1 (the §2.2 readability guard), because HCT tone
  /// fixes the luminance whatever the hue and chroma.
  static const double glowTone = 14;

  /// "Chroma limited to a mid range": the accent's chroma is clamped to
  /// [minChroma]…[maxChroma] (Material's A1 target chroma is 48).
  static const double minChroma = 16;
  static const double maxChroma = 48;

  /// Upper chroma of the glow, so the wash stays soft.
  static const double maxGlowChroma = 32;

  /// "Grey artwork (seed chroma very low) → fallback Brass": a seed below
  /// this HCT chroma is treated as grey. `Score` already drops colours below
  /// chroma 5 and hues covering 1 % of the image or less.
  static const double greyChroma = 12;

  /// Colours kept by the quantiser (as `ColorScheme.fromImageProvider`).
  static const int maxColors = 128;
}

/// Palette of artwork given as straight (non-premultiplied) RGBA bytes, four
/// per pixel. Pixels that are not fully opaque are ignored. Pure Dart, so it
/// can run in a background isolate (see `AccentEngine`).
Future<AccentPalette> paletteFromRgba(Uint8List rgba) async {
  return paletteFromSeed(await seedFromPixels(argbFromRgba(rgba)));
}

/// Opaque pixels of straight RGBA bytes as ARGB ints.
List<int> argbFromRgba(Uint8List rgba) {
  final pixels = <int>[];
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] != 0xFF) continue;
    pixels.add(0xFF000000 | (rgba[i] << 16) | (rgba[i + 1] << 8) | rgba[i + 2]);
  }
  return pixels;
}

/// The most vivid dominant colour of [argbPixels] (§2.2 step 1): quantise
/// (Celebi) and score with Material's `Score`. Null when nothing qualifies
/// (no pixels, or every colour is too grey or too rare).
Future<int?> seedFromPixels(List<int> argbPixels) async {
  if (argbPixels.isEmpty) return null;
  final quantized = await QuantizerCelebi().quantize(
    argbPixels,
    AccentRules.maxColors,
  );
  // Score returns the fallback only when no colour survives its filter.
  // A transparent value can never be a real (opaque) result.
  const none = 0x00000000;
  final ranked = Score.score(
    quantized.colorToCount,
    desired: 1,
    fallbackColorARGB: none,
  );
  return ranked.first == none ? null : ranked.first;
}

/// Accent dark / light, glow and data tone from a seed colour (§2.2 steps
/// 2–5, §2.5). A null or grey seed gives [AccentPalette.fallback].
AccentPalette paletteFromSeed(int? seedArgb) {
  if (seedArgb == null) return AccentPalette.fallback;
  final seed = Hct.fromInt(seedArgb);
  if (seed.chroma < AccentRules.greyChroma) return AccentPalette.fallback;

  final chroma = seed.chroma.clamp(
    AccentRules.minChroma,
    AccentRules.maxChroma,
  );
  final glowChroma = chroma < AccentRules.maxGlowChroma
      ? chroma
      : AccentRules.maxGlowChroma;
  final accentDark = Color(
    Hct.from(seed.hue, chroma, AccentRules.darkTone).toInt(),
  );
  return AccentPalette(
    accentDark: accentDark,
    accentLight: Color(
      Hct.from(seed.hue, chroma, AccentRules.lightTone).toInt(),
    ),
    glow: Color(Hct.from(seed.hue, glowChroma, AccentRules.glowTone).toInt()),
    dataTone: tone.dataTone(accentDark),
    onAccent: AccentPalette.fallback.onAccent,
  );
}
