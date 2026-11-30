import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import 'data_tone.dart' as tone;

/// The colours taken from the playing track's artwork
/// (`design-direction.md` §2.2 and §2.5). Built by `paletteFromSeed` /
/// `AccentEngine`; [fallback] is Brass.
///
/// A [ThemeExtension], so a theme can carry it and `AnimatedAccent` can
/// cross-fade between two palettes.
@immutable
class AccentPalette extends ThemeExtension<AccentPalette> {
  const AccentPalette({
    required this.accentDark,
    required this.accentLight,
    required this.glow,
    required this.dataTone,
    required this.onAccent,
  });

  /// Used when nothing plays, there is no artwork, or the artwork is grey:
  /// Brass `#F2C14E` (dark), Brass deep `#7A5A00` (light), the Second Summer
  /// glow `#3A2B0E`, and the data tone of Brass (`#C39302`).
  static final AccentPalette fallback = AccentPalette(
    accentDark: OffbeatColors.dark.brass,
    accentLight: OffbeatColors.light.brass,
    glow: OffbeatColors.dark.glow,
    dataTone: tone.dataTone(OffbeatColors.dark.brass),
    onAccent: OffbeatColors.dark.onAccent,
  );

  /// Accent in the dark theme: HCT tone 80, carries [onAccent] text. Also
  /// the accent fill in both themes.
  final Color accentDark;

  /// Accent in the light theme: HCT tone 40, readable on Bone.
  final Color accentLight;

  /// Wash behind the top of the player and detail headers (dark theme):
  /// HCT tone ≤ 22.
  final Color glow;

  /// Chart marks (§2.5): OKLCH L 0.69, chroma ≥ 0.11, hue of [accentDark].
  final Color dataTone;

  /// Text and icons on [accentDark].
  final Color onAccent;

  @override
  AccentPalette copyWith({
    Color? accentDark,
    Color? accentLight,
    Color? glow,
    Color? dataTone,
    Color? onAccent,
  }) {
    return AccentPalette(
      accentDark: accentDark ?? this.accentDark,
      accentLight: accentLight ?? this.accentLight,
      glow: glow ?? this.glow,
      dataTone: dataTone ?? this.dataTone,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  AccentPalette lerp(covariant AccentPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AccentPalette(
      accentDark: mix(accentDark, other.accentDark),
      accentLight: mix(accentLight, other.accentLight),
      glow: mix(glow, other.glow),
      dataTone: mix(dataTone, other.dataTone),
      onAccent: mix(onAccent, other.onAccent),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AccentPalette &&
      other.accentDark == accentDark &&
      other.accentLight == accentLight &&
      other.glow == glow &&
      other.dataTone == dataTone &&
      other.onAccent == onAccent;

  @override
  int get hashCode =>
      Object.hash(accentDark, accentLight, glow, dataTone, onAccent);

  @override
  String toString() =>
      'AccentPalette(dark: ${_hex(accentDark)}, light: ${_hex(accentLight)}, '
      'glow: ${_hex(glow)}, dataTone: ${_hex(dataTone)})';

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
}
