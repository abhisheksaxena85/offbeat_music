import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:offbeat_music/design/accent/accent_extractor.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/accent/data_tone.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../support.dart';
import 'images.dart';

Hct _hct(Color c) => Hct.fromInt(c.toARGB32());

/// AC3 and the §2.2 readability guard, for one palette.
void _expectToneRules(AccentPalette p, {String? reason}) {
  expect(_hct(p.accentDark).tone, closeTo(80, 2), reason: reason);
  expect(_hct(p.accentLight).tone, closeTo(40, 2), reason: reason);
  expect(_hct(p.glow).tone, lessThanOrEqualTo(22), reason: reason);
  expect(p.onAccent, OffbeatColors.dark.onAccent, reason: reason);
  expect(
    contrastRatio(p.onAccent, p.accentDark),
    greaterThanOrEqualTo(4.5),
    reason: reason,
  );
  expect(
    contrastRatio(OffbeatColors.dark.text1, p.glow),
    greaterThanOrEqualTo(7),
    reason: reason,
  );
  expect(
    contrastRatio(OffbeatColors.dark.text2, p.glow),
    greaterThanOrEqualTo(4.5),
    reason: reason,
  );
  // Light theme: the accent is a foreground on Bone (§9 accent-deep pair).
  expect(
    contrastRatio(p.accentLight, OffbeatColors.light.bg),
    greaterThanOrEqualTo(4.5),
    reason: reason,
  );
  expect(p.dataTone, dataTone(p.accentDark), reason: reason);
}

/// `design-direction.md` §2.3 (+ the two sleeves only in §2.5): colours A, B.
const _sleeves = <String, (String, String)>{
  'Low Tide Radio': ('#0F4C5C', '#F2D0A4'),
  'Paper Lanterns': ('#E4572E', '#F7EBD5'),
  'Night Bus to Nowhere': ('#2B3FD6', '#FFB8D1'),
  'Second Summer': ('#E3A72F', '#1D2A5B'),
  'Kitchen Dancing': ('#1F5B3A', '#F6E27F'),
  'Borrowed Sunlight': ('#5B2A6E', '#A7D8F5'),
  'Half Past Blue': ('#14213D', '#FCA311'),
  'Velvet Static': ('#6B1E2E', '#F3B6B6'),
  'Tin Roof Rain': ('#3A4A54', '#BEE9D7'),
  'Small Hours': ('#1A1A1A', '#C7B6FF'),
  'Marine Drive, 2 a.m.': ('#0B3954', '#FF8C7A'),
  'Postcards from the B-Side': ('#5C6B2E', '#F1E3C0'),
};

double _hueDistance(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

void main() {
  group('fallback palette (AC2)', () {
    test('is Brass and Brass deep, with the Second Summer glow', () {
      final f = AccentPalette.fallback;
      expect(hex(f.accentDark), '#F2C14E');
      expect(hex(f.accentLight), '#7A5A00');
      expect(hex(f.glow), '#3A2B0E');
      expect(hex(f.dataTone), '#C39302');
      expect(hex(f.onAccent), '#1B1505');
    });

    test('no seed gives the fallback', () {
      expect(paletteFromSeed(null), AccentPalette.fallback);
    });

    final greys = <String, Uint8List>{
      'mid grey': solid(fromHex('#808080')),
      'black': solid(fromHex('#000000')),
      'white': solid(fromHex('#FFFFFF')),
      'grey gradient': gradient(fromHex('#101010'), fromHex('#F0F0F0')),
      'grey noise': greyNoise(seed: 7),
      // Faint tints: HCT chroma well below the grey threshold.
      'warm near-grey': solid(fromHex('#8C8780')),
      'cool near-grey': solid(fromHex('#7F868C')),
      'tinted noise': greyNoise(seed: 3, tint: const (6, 0, -4)),
      // A vivid speck on 0.5 % of a grey sleeve is not "dominant".
      'grey with a red speck': speck(
        fromHex('#777777'),
        fromHex('#E4572E'),
        share: 0.005,
      ),
      'fully transparent': solid(const Color(0x00E4572E)),
      'empty': Uint8List(0),
    };
    for (final MapEntry(key: name, value: rgba) in greys.entries) {
      test('$name artwork gives the fallback', () async {
        expect(await paletteFromRgba(rgba), AccentPalette.fallback);
      });
    }

    test('the grey threshold sits between those tints and real colour', () {
      expect(_hct(fromHex('#8C8780')).chroma, lessThan(AccentRules.greyChroma));
      expect(_hct(fromHex('#7F868C')).chroma, lessThan(AccentRules.greyChroma));
      // The least colourful accent among the mock-ups (Low Tide Radio).
      expect(
        _hct(fromHex('#F2C9A0')).chroma,
        greaterThan(AccentRules.greyChroma),
      );
    });
  });

  group('tone rules (AC3)', () {
    test('hold for every hue and seed chroma', () {
      for (var hue = 0; hue < 360; hue += 5) {
        for (final chroma in [13.0, 30.0, 60.0, 120.0]) {
          for (final t in [20.0, 50.0, 85.0]) {
            final seed = Hct.from(hue.toDouble(), chroma, t);
            if (seed.chroma < AccentRules.greyChroma) continue; // out of gamut
            final p = paletteFromSeed(seed.toInt());
            expect(p, isNot(AccentPalette.fallback));
            _expectToneRules(p, reason: 'hue $hue chroma $chroma tone $t');
          }
        }
      }
    });

    test('keep the seed hue', () {
      for (var hue = 0; hue < 360; hue += 15) {
        final p = paletteFromSeed(Hct.from(hue.toDouble(), 40, 50).toInt());
        // Gamut mapping keeps hue; 8-bit rounding moves it a little.
        expect(
          _hueDistance(_hct(p.accentDark).hue, hue.toDouble()),
          lessThan(4),
        );
        expect(
          _hueDistance(_hct(p.accentLight).hue, hue.toDouble()),
          lessThan(4),
        );
      }
    });

    test('limit chroma to the mid range', () {
      // Very vivid red seed: the accent is held at the upper limit.
      final vivid = paletteFromSeed(fromHex('#FF0000').toARGB32());
      expect(_hct(vivid.accentDark).chroma, lessThanOrEqualTo(49));
      expect(_hct(vivid.glow).chroma, lessThanOrEqualTo(33));
      // Faint but not grey seed (chroma ≈ 13): raised to the lower limit.
      final faint = paletteFromSeed(Hct.from(250, 13, 60).toInt());
      expect(_hct(faint.accentDark).chroma, closeTo(16, 1));
    });

    test('hold for solid, gradient and two-colour artwork', () async {
      final images = <String, Uint8List>{
        'solid red': solid(fromHex('#E4572E')),
        'solid teal': solid(fromHex('#0F4C5C')),
        'solid violet': solid(fromHex('#5B2A6E')),
        'blue to pink gradient': gradient(
          fromHex('#2B3FD6'),
          fromHex('#FFB8D1'),
        ),
        'colour noise': colourNoise(seed: 11),
      };
      for (final MapEntry(key: name, value: rgba) in images.entries) {
        final p = await paletteFromRgba(rgba);
        expect(p, isNot(AccentPalette.fallback), reason: name);
        _expectToneRules(p, reason: name);
      }
    });
  });

  group('the twelve sample sleeves (two-colour images)', () {
    for (final MapEntry(key: name, value: (a, b)) in _sleeves.entries) {
      test(name, () async {
        final rgba = twoColour(fromHex(a), fromHex(b));
        final p = await paletteFromRgba(rgba);
        expect(p, isNot(AccentPalette.fallback));
        _expectToneRules(p, reason: name);
        // The seed is one of the sleeve's two colours.
        final hue = _hct(p.accentDark).hue;
        final nearest = math.min(
          _hueDistance(hue, _hct(fromHex(a)).hue),
          _hueDistance(hue, _hct(fromHex(b)).hue),
        );
        expect(
          nearest,
          lessThan(6),
          reason: '$name accent ${hex(p.accentDark)}',
        );
      });
    }

    test('Small Hours takes the violet, not the near-black', () async {
      final p = await paletteFromRgba(
        twoColour(fromHex('#1A1A1A'), fromHex('#C7B6FF')),
      );
      expect(
        _hueDistance(_hct(p.accentDark).hue, _hct(fromHex('#C7B6FF')).hue),
        lessThan(6),
      );
    });
  });

  group('pixels', () {
    test('only fully opaque pixels count', () {
      final rgba = Uint8List.fromList([
        0x10, 0x20, 0x30, 0xFF, // opaque
        0xE4, 0x57, 0x2E, 0x80, // half transparent
        0xE4, 0x57, 0x2E, 0x00, // transparent
      ]);
      expect(argbFromRgba(rgba), [0xFF102030]);
    });

    test('transparent areas do not count as black', () async {
      final rgba = speck(
        const Color(0x00000000),
        fromHex('#2B3FD6'),
        share: 0.2,
      );
      final p = await paletteFromRgba(rgba);
      final solidBlue = await paletteFromRgba(solid(fromHex('#2B3FD6')));
      expect(p, solidBlue);
    });
  });
}
