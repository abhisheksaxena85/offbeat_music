import 'package:flutter/material.dart';

/// Lamplight colour tokens (`design-direction.md` §2.1), one set per theme.
///
/// Read them with `Theme.of(context).extension<OffbeatColors>()!`. Names follow
/// the document: `surface-1` is [surface1], `text-1` is [text1], and so on.
/// The accent from artwork arrives in WI-016; until then [brass] is the accent.
@immutable
class OffbeatColors extends ThemeExtension<OffbeatColors> {
  const OffbeatColors({
    required this.bg,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.line,
    required this.text1,
    required this.text2,
    required this.text3,
    required this.brass,
    required this.accentFill,
    required this.onAccent,
    required this.danger,
    required this.ok,
    required this.scrim,
    required this.glow,
  });

  /// Dark theme, the default. "Soot" background, "Paper" text.
  static const dark = OffbeatColors(
    bg: Color(0xFF131110),
    surface1: Color(0xFF1C1917),
    surface2: Color(0xFF272320),
    surface3: Color(0xFF35302B),
    // text-1 #F4EEE6 at 10 % (0x1A = 26/255).
    line: Color(0x1AF4EEE6),
    text1: Color(0xFFF4EEE6),
    text2: Color(0xFFB8AFA4),
    text3: Color(0xFF988F84),
    brass: Color(0xFFF2C14E),
    accentFill: Color(0xFFF2C14E),
    onAccent: Color(0xFF1B1505),
    danger: Color(0xFFFF7A6B),
    ok: Color(0xFF8FD9A8),
    // #000000 at 55 % (0x8C = 140/255).
    scrim: Color(0x8C000000),
    // Glow of the sleeve whose accent is brass ("Second Summer", §2.3).
    glow: Color(0xFF3A2B0E),
  );

  /// Light theme. "Bone" background, "Ink" text, "Brass deep" accent.
  static const light = OffbeatColors(
    bg: Color(0xFFEDEAE4),
    surface1: Color(0xFFF6F4F0),
    surface2: Color(0xFFFFFFFF),
    surface3: Color(0xFFE2DED6),
    // text-1 #171411 at 10 % (0x1A = 26/255).
    line: Color(0x1A171411),
    text1: Color(0xFF171411),
    text2: Color(0xFF575049),
    text3: Color(0xFF6F675E),
    brass: Color(0xFF7A5A00),
    accentFill: Color(0xFFF2C14E),
    onAccent: Color(0xFF1B1505),
    danger: Color(0xFFB3261E),
    ok: Color(0xFF1A6E3D),
    // #171411 at 35 % (0x59 = 89/255).
    scrim: Color(0x59171411),
    // Light glow = the accent at 55 % (design generator `kit.js`); brass
    // #F2C14E at 55 % (0x8C = 140/255).
    glow: Color(0x8CF2C14E),
  );

  /// App background.
  final Color bg;

  /// Cards, list groups, inputs.
  final Color surface1;

  /// Dock, sheets, menus.
  final Color surface2;

  /// Pressed, selected, tracks of sliders.
  final Color surface3;

  /// Hairlines and outlines.
  final Color line;

  /// Primary text and icons.
  final Color text1;

  /// Secondary text.
  final Color text2;

  /// Meta and timestamps.
  final Color text3;

  /// Fallback accent, used when nothing plays or the artwork is grey
  /// ("Brass" in dark, "Brass deep" in light).
  final Color brass;

  /// Filled chips and buttons (`accent-fill`).
  final Color accentFill;

  /// Text and icons on an accent fill (`on-accent`).
  final Color onAccent;

  /// Destructive actions and errors.
  final Color danger;

  /// Success.
  final Color ok;

  /// Behind sheets.
  final Color scrim;

  /// Soft wash behind the top of the player and detail headers (§2.2).
  /// Fallback for brass; WI-016 derives it from the artwork.
  final Color glow;

  @override
  OffbeatColors copyWith({
    Color? bg,
    Color? surface1,
    Color? surface2,
    Color? surface3,
    Color? line,
    Color? text1,
    Color? text2,
    Color? text3,
    Color? brass,
    Color? accentFill,
    Color? onAccent,
    Color? danger,
    Color? ok,
    Color? scrim,
    Color? glow,
  }) {
    return OffbeatColors(
      bg: bg ?? this.bg,
      surface1: surface1 ?? this.surface1,
      surface2: surface2 ?? this.surface2,
      surface3: surface3 ?? this.surface3,
      line: line ?? this.line,
      text1: text1 ?? this.text1,
      text2: text2 ?? this.text2,
      text3: text3 ?? this.text3,
      brass: brass ?? this.brass,
      accentFill: accentFill ?? this.accentFill,
      onAccent: onAccent ?? this.onAccent,
      danger: danger ?? this.danger,
      ok: ok ?? this.ok,
      scrim: scrim ?? this.scrim,
      glow: glow ?? this.glow,
    );
  }

  @override
  OffbeatColors lerp(covariant OffbeatColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return OffbeatColors(
      bg: mix(bg, other.bg),
      surface1: mix(surface1, other.surface1),
      surface2: mix(surface2, other.surface2),
      surface3: mix(surface3, other.surface3),
      line: mix(line, other.line),
      text1: mix(text1, other.text1),
      text2: mix(text2, other.text2),
      text3: mix(text3, other.text3),
      brass: mix(brass, other.brass),
      accentFill: mix(accentFill, other.accentFill),
      onAccent: mix(onAccent, other.onAccent),
      danger: mix(danger, other.danger),
      ok: mix(ok, other.ok),
      scrim: mix(scrim, other.scrim),
      glow: mix(glow, other.glow),
    );
  }
}
