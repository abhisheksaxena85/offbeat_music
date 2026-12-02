// "One fixed colour" swatches (owner decision 2026-11-30): the dark values
// as drawn on B-S61-Appearance, the light values derived with the WI-016
// rules (HCT tone 40, same hue), and the design-direction.md §9 contrast
// rules for each.
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:offbeat_music/design/accent/accent_extractor.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/settings/domain/fixed_accent.dart';

import '../../../design/support.dart';

Hct _hct(Color c) => Hct.fromInt(c.toARGB32());

/// Smallest angle between two hues, in degrees.
double _hueDistance(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

void main() {
  test('the four swatches drawn on B-S61-Appearance, Brass first', () {
    expect(
      {for (final accent in FixedAccent.values) accent.name: hex(accent.dark)},
      {
        'brass': '#F2C14E',
        'periwinkle': '#AEB8FF',
        'coral': '#FF9F85',
        'mint': '#A8DDB5',
      },
    );
    expect(FixedAccent.values.first, FixedAccent.brass);
  });

  test('Brass is the fallback accent in both themes', () {
    expect(FixedAccent.brass.dark, AccentPalette.fallback.accentDark);
    expect(FixedAccent.brass.light, AccentPalette.fallback.accentLight);
    expect(hex(FixedAccent.brass.light), '#7A5A00');
  });

  test('derived light accents, as recorded in WI-021', () {
    expect(hex(FixedAccent.periwinkle.light), '#505A9A');
    expect(hex(FixedAccent.coral.light), '#944934');
    expect(hex(FixedAccent.mint.light), '#386848');
  });

  for (final accent in FixedAccent.values) {
    group(accent.name, () {
      test('light accent: same hue at HCT tone 40 (WI-016 rules)', () {
        final dark = _hct(accent.dark);
        final light = _hct(accent.light);

        expect(light.tone, closeTo(AccentRules.lightTone, 1));
        expect(_hueDistance(light.hue, dark.hue), lessThan(2));
        expect(
          light.chroma,
          lessThanOrEqualTo(AccentRules.maxChroma + 1),
          reason: 'chroma clamped as for artwork',
        );
      });

      test('§9: on-accent ink on the dark value, at least 4.5:1', () {
        expect(
          contrastRatio(OffbeatColors.dark.onAccent, accent.dark),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('§9: the light value on bg (Bone), at least 4.5:1', () {
        expect(
          contrastRatio(accent.light, OffbeatColors.light.bg),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('§9: the dark value on the dark bg, at least 3:1', () {
        expect(
          contrastRatio(accent.dark, OffbeatColors.dark.bg),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }

  test('WI-039: each colour\'s palette is the swatch as drawn (Brass: the '
      'fallback), with a glow made from it', () {
    expect(FixedAccent.brass.palette, AccentPalette.fallback);
    for (final accent in FixedAccent.values.skip(1)) {
      final palette = accent.palette;
      expect(palette.accentDark, accent.dark, reason: accent.name);
      expect(palette.accentLight, accent.light, reason: accent.name);
      expect(palette.glow, isNot(AccentPalette.fallback.glow));
      expect(palette.onAccent, AccentPalette.fallback.onAccent);
    }
  });
}
