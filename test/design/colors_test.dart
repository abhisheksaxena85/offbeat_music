// AC1: every colour value in design-direction.md §2.1 exists as a token with
// the same hex value.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'support.dart';

/// One row of §2.1: token, dark value, light value, alpha as written there.
class _Row {
  const _Row(
    this.token,
    this.read,
    this.dark,
    this.light, {
    this.darkAlpha = 1,
    this.lightAlpha = 1,
  });
  final String token;
  final Color Function(OffbeatColors) read;
  final String dark;
  final String light;
  final double darkAlpha;
  final double lightAlpha;
}

// design-direction.md §2.1, row by row.
final _rows = <_Row>[
  _Row('bg', (c) => c.bg, '#131110', '#EDEAE4'),
  _Row('surface-1', (c) => c.surface1, '#1C1917', '#F6F4F0'),
  _Row('surface-2', (c) => c.surface2, '#272320', '#FFFFFF'),
  _Row('surface-3', (c) => c.surface3, '#35302B', '#E2DED6'),
  _Row(
    'line',
    (c) => c.line,
    '#F4EEE6',
    '#171411',
    darkAlpha: 0.10,
    lightAlpha: 0.10,
  ),
  _Row('text-1', (c) => c.text1, '#F4EEE6', '#171411'),
  _Row('text-2', (c) => c.text2, '#B8AFA4', '#575049'),
  _Row('text-3', (c) => c.text3, '#988F84', '#6F675E'),
  _Row('accent (fallback) = brass', (c) => c.brass, '#F2C14E', '#7A5A00'),
  _Row('accent-fill', (c) => c.accentFill, '#F2C14E', '#F2C14E'),
  _Row('on-accent', (c) => c.onAccent, '#1B1505', '#1B1505'),
  _Row('danger', (c) => c.danger, '#FF7A6B', '#B3261E'),
  _Row('ok', (c) => c.ok, '#8FD9A8', '#1A6E3D'),
  _Row(
    'scrim',
    (c) => c.scrim,
    '#000000',
    '#171411',
    darkAlpha: 0.55,
    lightAlpha: 0.35,
  ),
];

void main() {
  test('§2.1 has 14 rows and every one is checked', () {
    expect(_rows, hasLength(14));
  });

  for (final row in _rows) {
    test('${row.token}: dark ${row.dark}, light ${row.light}', () {
      final dark = row.read(OffbeatColors.dark);
      final light = row.read(OffbeatColors.light);

      expect(hex(dark), row.dark);
      expect(hex(light), row.light);
      // 8-bit alpha: within one step of the percentage in the document.
      expect(dark.a, closeTo(row.darkAlpha, 1 / 255));
      expect(light.a, closeTo(row.lightAlpha, 1 / 255));
    });
  }

  test('accent-fill is "same as accent" in dark', () {
    expect(OffbeatColors.dark.accentFill, OffbeatColors.dark.brass);
  });

  test('line is text-1 at 10 %', () {
    for (final c in [OffbeatColors.dark, OffbeatColors.light]) {
      expect(hex(c.line), hex(c.text1));
    }
  });

  group('glow fallback (not in §2.1)', () {
    test('dark: the glow of "Second Summer", whose accent is brass (§2.3)', () {
      // §2.3 row: Second Summer, accent (dark) #F2C14E, glow #3A2B0E.
      expect(hex(OffbeatColors.dark.brass), '#F2C14E');
      expect(OffbeatColors.dark.glow.a, 1);
      expect(hex(OffbeatColors.dark.glow), '#3A2B0E');
    });

    test('light: brass at 55 %, the rule in the design generator', () {
      expect(hex(OffbeatColors.light.glow), '#F2C14E');
      expect(OffbeatColors.light.glow.a, closeTo(0.55, 1 / 255));
    });
  });

  test('lerp and copyWith keep every field', () {
    const d = OffbeatColors.dark;
    const l = OffbeatColors.light;
    expect(d.lerp(l, 0).bg, d.bg);
    expect(d.lerp(l, 1).text3.toARGB32(), l.text3.toARGB32());
    expect(d.lerp(null, 0.5), same(d));
    expect(d.copyWith(glow: l.glow).glow, l.glow);
    expect(d.copyWith().surface2, d.surface2);
  });
}
