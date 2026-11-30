// AC2: every row of the contrast table in design-direction.md §9 is asserted:
// the computed WCAG ratio is at least the ratio the row needs.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'support.dart';

/// One row of §9. [fg] and [bg] are the colours under test: tokens where the
/// row names a token, the sample sleeve colours (§2.3) otherwise.
class _Pair {
  const _Pair(
    this.theme,
    this.pair,
    this.fgHex,
    this.bgHex,
    this.ratio,
    this.needs,
    this.fg,
    this.bg,
  );
  final String theme;
  final String pair;
  final String fgHex;
  final String bgHex;

  /// Ratio as printed in the table.
  final double ratio;
  final double needs;
  final Color fg;
  final Color bg;
}

const _d = OffbeatColors.dark;
const _l = OffbeatColors.light;

final _tokenPairs = <_Pair>[
  _Pair(
    'dark',
    'text-1 on bg',
    '#F4EEE6',
    '#131110',
    16.33,
    4.5,
    _d.text1,
    _d.bg,
  ),
  _Pair(
    'dark',
    'text-2 on bg',
    '#B8AFA4',
    '#131110',
    8.70,
    4.5,
    _d.text2,
    _d.bg,
  ),
  _Pair(
    'dark',
    'text-3 on bg',
    '#988F84',
    '#131110',
    5.91,
    4.5,
    _d.text3,
    _d.bg,
  ),
  _Pair(
    'dark',
    'text-1 on surface-1',
    '#F4EEE6',
    '#1C1917',
    15.17,
    4.5,
    _d.text1,
    _d.surface1,
  ),
  _Pair(
    'dark',
    'text-2 on surface-1',
    '#B8AFA4',
    '#1C1917',
    8.08,
    4.5,
    _d.text2,
    _d.surface1,
  ),
  _Pair(
    'dark',
    'text-3 on surface-1',
    '#988F84',
    '#1C1917',
    5.49,
    4.5,
    _d.text3,
    _d.surface1,
  ),
  _Pair(
    'dark',
    'text-1 on surface-2',
    '#F4EEE6',
    '#272320',
    13.52,
    4.5,
    _d.text1,
    _d.surface2,
  ),
  _Pair(
    'dark',
    'text-2 on surface-2',
    '#B8AFA4',
    '#272320',
    7.20,
    4.5,
    _d.text2,
    _d.surface2,
  ),
  _Pair(
    'dark',
    'text-3 on surface-2',
    '#988F84',
    '#272320',
    4.90,
    4.5,
    _d.text3,
    _d.surface2,
  ),
  _Pair(
    'dark',
    'text-1 on surface-3',
    '#F4EEE6',
    '#35302B',
    11.32,
    4.5,
    _d.text1,
    _d.surface3,
  ),
  _Pair(
    'dark',
    'text-2 on surface-3',
    '#B8AFA4',
    '#35302B',
    6.03,
    4.5,
    _d.text2,
    _d.surface3,
  ),
  _Pair(
    'dark',
    'accent (brass) on bg',
    '#F2C14E',
    '#131110',
    11.22,
    3.0,
    _d.brass,
    _d.bg,
  ),
  _Pair(
    'dark',
    'accent (brass) on surface-2',
    '#F2C14E',
    '#272320',
    9.29,
    3.0,
    _d.brass,
    _d.surface2,
  ),
  _Pair(
    'dark',
    'on-accent on accent',
    '#1B1505',
    '#F2C14E',
    10.82,
    4.5,
    _d.onAccent,
    _d.accentFill,
  ),
  _Pair(
    'dark',
    'danger on bg',
    '#FF7A6B',
    '#131110',
    7.40,
    4.5,
    _d.danger,
    _d.bg,
  ),
  _Pair('dark', 'ok on bg', '#8FD9A8', '#131110', 11.35, 4.5, _d.ok, _d.bg),
  _Pair(
    'light',
    'text-1 on bg',
    '#171411',
    '#EDEAE4',
    15.28,
    4.5,
    _l.text1,
    _l.bg,
  ),
  _Pair(
    'light',
    'text-2 on bg',
    '#575049',
    '#EDEAE4',
    6.60,
    4.5,
    _l.text2,
    _l.bg,
  ),
  _Pair(
    'light',
    'text-3 on bg',
    '#6F675E',
    '#EDEAE4',
    4.63,
    4.5,
    _l.text3,
    _l.bg,
  ),
  _Pair(
    'light',
    'text-1 on surface-1',
    '#171411',
    '#F6F4F0',
    16.70,
    4.5,
    _l.text1,
    _l.surface1,
  ),
  _Pair(
    'light',
    'text-2 on surface-1',
    '#575049',
    '#F6F4F0',
    7.22,
    4.5,
    _l.text2,
    _l.surface1,
  ),
  _Pair(
    'light',
    'text-3 on surface-1',
    '#6F675E',
    '#F6F4F0',
    5.06,
    4.5,
    _l.text3,
    _l.surface1,
  ),
  _Pair(
    'light',
    'text-1 on surface-2',
    '#171411',
    '#FFFFFF',
    18.35,
    4.5,
    _l.text1,
    _l.surface2,
  ),
  _Pair(
    'light',
    'text-2 on surface-2',
    '#575049',
    '#FFFFFF',
    7.93,
    4.5,
    _l.text2,
    _l.surface2,
  ),
  _Pair(
    'light',
    'text-3 on surface-2',
    '#6F675E',
    '#FFFFFF',
    5.56,
    4.5,
    _l.text3,
    _l.surface2,
  ),
  _Pair(
    'light',
    'text-1 on surface-3',
    '#171411',
    '#E2DED6',
    13.68,
    4.5,
    _l.text1,
    _l.surface3,
  ),
  _Pair(
    'light',
    'text-2 on surface-3',
    '#575049',
    '#E2DED6',
    5.91,
    4.5,
    _l.text2,
    _l.surface3,
  ),
  _Pair(
    'light',
    'accent-deep on bg',
    '#7A5A00',
    '#EDEAE4',
    5.32,
    4.5,
    _l.brass,
    _l.bg,
  ),
  _Pair(
    'light',
    'accent-deep on surface-2',
    '#7A5A00',
    '#FFFFFF',
    6.38,
    4.5,
    _l.brass,
    _l.surface2,
  ),
  _Pair(
    'light',
    'on-accent on accent fill',
    '#1B1505',
    '#F2C14E',
    10.82,
    4.5,
    _l.onAccent,
    _l.accentFill,
  ),
  _Pair(
    'light',
    'bg label on ink button',
    '#EDEAE4',
    '#171411',
    15.28,
    4.5,
    _l.bg,
    _l.text1,
  ),
  _Pair(
    'light',
    'danger on bg',
    '#B3261E',
    '#EDEAE4',
    5.44,
    4.5,
    _l.danger,
    _l.bg,
  ),
  _Pair('light', 'ok on bg', '#1A6E3D', '#EDEAE4', 5.23, 4.5, _l.ok, _l.bg),
];

/// The sample sleeves in §9: accent, glow and the four printed ratios
/// (accent on bg, on-accent on accent, text-1 on glow, text-2 on glow).
const _sleeves = <(String, String, String, List<double>)>[
  ('Low Tide Radio', '#F2C9A0', '#0E2A30', [12.23, 11.80, 13.08, 6.97]),
  ('Paper Lanterns', '#FF9F85', '#3A1A10', [9.46, 9.13, 13.65, 7.27]),
  ('Night Bus to Nowhere', '#AEB8FF', '#141A45', [9.95, 9.60, 14.42, 7.68]),
  ('Second Summer', '#F2C14E', '#3A2B0E', [11.22, 10.82, 11.89, 6.34]),
  ('Kitchen Dancing', '#A8DDB5', '#10281B', [12.26, 11.83, 13.58, 7.24]),
  ('Borrowed Sunlight', '#A7D8F5', '#2A1533', [12.36, 11.92, 14.53, 7.74]),
  ('Half Past Blue', '#FFC56B', '#101A30', [12.06, 11.64, 15.03, 8.01]),
  ('Velvet Static', '#F5B5BC', '#33111A', [10.95, 10.57, 14.74, 7.85]),
  ('Tin Roof Rain', '#BEE9D7', '#1A2227', [14.19, 13.69, 13.99, 7.45]),
  ('Small Hours', '#C7B6FF', '#1F1A33', [10.37, 10.00, 14.53, 7.74]),
];

List<_Pair> _sleevePairs() => [
  for (final (name, accent, glow, r) in _sleeves) ...[
    _Pair(
      'dark',
      'accent $accent on bg — $name',
      accent,
      '#131110',
      r[0],
      3.0,
      fromHex(accent),
      _d.bg,
    ),
    _Pair(
      'dark',
      'on-accent on $accent',
      '#1B1505',
      accent,
      r[1],
      4.5,
      _d.onAccent,
      fromHex(accent),
    ),
    _Pair(
      'dark',
      'text-1 on glow $glow',
      '#F4EEE6',
      glow,
      r[2],
      7.0,
      _d.text1,
      fromHex(glow),
    ),
    _Pair(
      'dark',
      'text-2 on glow $glow',
      '#B8AFA4',
      glow,
      r[3],
      4.5,
      _d.text2,
      fromHex(glow),
    ),
  ],
];

void main() {
  final pairs = [..._tokenPairs, ..._sleevePairs()];

  test('the table has 73 pairs, as §9 states', () {
    expect(_tokenPairs, hasLength(33));
    expect(pairs, hasLength(73));
  });

  for (final p in pairs) {
    test('${p.theme} | ${p.pair} ≥ ${p.needs}:1', () {
      // The colours under test are the ones the row names.
      expect(hex(p.fg), p.fgHex, reason: 'foreground');
      expect(hex(p.bg), p.bgHex, reason: 'background');

      final ratio = contrastRatio(p.fg, p.bg);
      expect(ratio, greaterThanOrEqualTo(p.needs));
      // Cross-check with the ratio printed in the document.
      expect(ratio, closeTo(p.ratio, 0.006));
    });
  }
}
