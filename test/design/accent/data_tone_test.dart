import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/data_tone.dart';

import '../support.dart';

/// `design-direction.md` §2.5: sleeve → (accent dark, data tone).
const _table = <String, (String, String)>{
  'Low Tide Radio': ('#F2C9A0', '#C98D4B'),
  'Paper Lanterns': ('#FF9F85', '#DB7F66'),
  'Night Bus to Nowhere': ('#AEB8FF', '#8B94DF'),
  'Second Summer': ('#F2C14E', '#C39302'),
  'Kitchen Dancing': ('#A8DDB5', '#63AF79'),
  'Borrowed Sunlight': ('#A7D8F5', '#4CA6D5'),
  'Half Past Blue': ('#FFC56B', '#C79031'),
  'Velvet Static': ('#F5B5BC', '#D67E8A'),
  'Tin Roof Rain': ('#BEE9D7', '#49B18E'),
  'Small Hours': ('#C7B6FF', '#A08DD8'),
  'Marine Drive, 2 a.m.': ('#FFA99B', '#D78073'),
  'Postcards from the B-Side': ('#DCD78A', '#A59F47'),
};

void main() {
  group('data tone matches design-direction.md §2.5 exactly (AC1)', () {
    for (final MapEntry(key: sleeve, value: (accent, tone)) in _table.entries) {
      test(sleeve, () {
        expect(hex(dataTone(fromHex(accent))), tone);
      });
    }
  });

  test('the table has all twelve sample sleeves', () {
    expect(_table, hasLength(12));
  });

  group('rule', () {
    test('lightness is 0.69 and chroma is at least 0.11', () {
      for (final (accent, _) in _table.values) {
        final t = Oklch.fromColor(dataTone(fromHex(accent)));
        // 8-bit rounding moves L and C by well under 0.01.
        expect(t.lightness, closeTo(dataToneLightness, 0.01), reason: accent);
        expect(t.chroma, greaterThan(dataToneMinChroma - 0.01), reason: accent);
      }
    });

    test('keeps the accent hue', () {
      for (final (accent, _) in _table.values) {
        final a = Oklch.fromColor(fromHex(accent));
        final t = Oklch.fromColor(dataTone(fromHex(accent)));
        expect(t.hue, closeTo(a.hue, 0.05), reason: accent);
      }
    });

    test('keeps chroma that is already above the floor', () {
      // A coral already at L 0.69 with chroma 0.15 (inside sRGB, so no
      // clamping): the data tone is the colour itself.
      final coral = const Oklch(0.69, 0.15, 0.5).toColor();
      expect(Oklch.fromColor(coral).chroma, closeTo(0.15, 0.005));
      expect(hex(dataTone(coral)), hex(coral));
    });

    test('is opaque and ignores the alpha of the input', () {
      final a = fromHex('#AEB8FF');
      expect(dataTone(a.withAlpha(0x40)), dataTone(a));
      expect(dataTone(a).a, 1.0);
    });

    test('OKLCH round trip is exact for 8-bit colours', () {
      for (final (accent, tone) in _table.values) {
        for (final h in [accent, tone]) {
          expect(hex(Oklch.fromColor(fromHex(h)).toColor()), h);
        }
      }
    });

    test('ΔE OK is zero for equal colours and symmetric', () {
      final a = fromHex('#F2C14E');
      final b = fromHex('#C39302');
      expect(Oklch.deltaE(a, a), 0);
      expect(Oklch.deltaE(a, b), closeTo(Oklch.deltaE(b, a), 1e-12));
      expect(Oklch.deltaE(a, b), greaterThan(0.05));
    });
  });
}
