import 'package:flutter/material.dart';

import '../../tokens/colors.dart';

/// Colour roles the controls share, read from the theme (`design-direction.md`
/// §2.1, §2.2 and the design generator's `kit.js`).
///
/// The accent follows the theme: `colorScheme.primary` and
/// [OffbeatColors.accentFill] are Brass until `themeWithAccent` (WI-016)
/// puts the playing track's accent in.
@immutable
class ControlColors {
  const ControlColors._({
    required this.tokens,
    required this.accent,
    required this.primaryFill,
    required this.onPrimaryFill,
    required this.selectedChipFill,
    required this.onSelectedChipFill,
  });

  factory ControlColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    final dark = theme.brightness == Brightness.dark;
    return ControlColors._(
      tokens: c,
      accent: theme.colorScheme.primary,
      // Owner decision 2026-11-30: dark = the accent with on-accent ink;
      // light = Ink fill with a Bone label.
      primaryFill: dark ? c.accentFill : c.text1,
      onPrimaryFill: dark ? c.onAccent : c.bg,
      // Owner decision 2026-11-30: `accentFill` is for selected chips only,
      // in both themes.
      selectedChipFill: c.accentFill,
      onSelectedChipFill: c.onAccent,
    );
  }

  /// The theme's Lamplight tokens.
  final OffbeatColors tokens;

  /// The accent as a foreground (tone 80 on dark, tone 40 on light): focused
  /// field outline, current item.
  final Color accent;

  /// Fill of the primary pill and of a switch that is on.
  final Color primaryFill;

  /// Label and icon on [primaryFill].
  final Color onPrimaryFill;

  /// Fill of a selected chip.
  final Color selectedChipFill;

  /// Label on [selectedChipFill].
  final Color onSelectedChipFill;

  /// Pressed background for controls that sit on `bg`, `surface-1` or
  /// `surface-2`, or have no fill: `surface-3` ("pressed, selected", §2.1).
  Color get pressedSurface => tokens.surface3;

  /// Pressed background for a filled control: its content colour at
  /// [pressedOverlayOpacity] over its fill.
  static Color pressedFill(Color fill, Color content) =>
      Color.alphaBlend(content.withValues(alpha: pressedOverlayOpacity), fill);

  /// Opacity of the content colour laid over a pressed fill.
  static const double pressedOverlayOpacity = 0.12;

  /// Opacity of a disabled control. The design has no disabled look; this is
  /// the WI-017 choice (recorded in its "After").
  static const double disabledOpacity = 0.4;
}
