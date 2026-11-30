import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/accent_extractor.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/accent/animated_accent.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/motion.dart';

import '../support.dart';

final _blue = paletteFromSeed(fromHex('#2B3FD6').toARGB32());

/// Every token of [c], as `OffbeatColors` has no value equality.
List<int> _tokens(OffbeatColors? c) => [
  for (final color in [
    c!.bg,
    c.surface1,
    c.surface2,
    c.surface3,
    c.line,
    c.text1,
    c.text2,
    c.text3,
    c.brass,
    c.accentFill,
    c.onAccent,
    c.danger,
    c.ok,
    c.scrim,
    c.glow,
  ])
    color.toARGB32(),
];

/// Records the theme seen below [AnimatedAccent].
class _Probe extends StatelessWidget {
  const _Probe(this.seen);

  final List<ThemeData> seen;

  @override
  Widget build(BuildContext context) {
    seen.add(Theme.of(context));
    return const SizedBox();
  }
}

Widget _host(
  AccentPalette palette,
  List<ThemeData> seen, {
  bool reduceMotion = false,
  ThemeData? theme,
}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Theme(
      data: theme ?? OffbeatTheme.dark,
      child: AnimatedAccent(palette: palette, child: _Probe(seen)),
    ),
  );
}

void main() {
  group('themeWithAccent', () {
    test('the fallback reproduces the WI-015 dark theme colours', () {
      final t = themeWithAccent(OffbeatTheme.dark, AccentPalette.fallback);
      expect(t.colorScheme, OffbeatTheme.dark.colorScheme);
      expect(
        _tokens(t.extension<OffbeatColors>()),
        _tokens(OffbeatColors.dark),
      );
      expect(t.extension<AccentPalette>(), AccentPalette.fallback);
    });

    test('the fallback reproduces the WI-015 light theme colours', () {
      final t = themeWithAccent(OffbeatTheme.light, AccentPalette.fallback);
      expect(t.colorScheme, OffbeatTheme.light.colorScheme);
      final c = t.extension<OffbeatColors>()!;
      expect(_tokens(c), _tokens(OffbeatColors.light));
      expect(c.glow.toARGB32(), 0x8CF2C14E);
    });

    test('dark theme: accent dark, its glow, ink on the fill', () {
      final t = themeWithAccent(OffbeatTheme.dark, _blue);
      final c = t.extension<OffbeatColors>()!;
      expect(t.colorScheme.primary, _blue.accentDark);
      expect(t.colorScheme.onPrimary, OffbeatColors.dark.onAccent);
      expect(t.colorScheme.secondary, _blue.accentDark);
      expect(t.colorScheme.onSecondary, _blue.onAccent);
      expect(c.accentFill, _blue.accentDark);
      expect(c.glow, _blue.glow);
      expect(t.extension<AccentPalette>(), _blue);
    });

    test('light theme: accent light as foreground, accent dark as fill', () {
      final t = themeWithAccent(OffbeatTheme.light, _blue);
      final c = t.extension<OffbeatColors>()!;
      expect(t.colorScheme.primary, _blue.accentLight);
      expect(t.colorScheme.onPrimary, OffbeatColors.light.bg);
      expect(t.colorScheme.secondary, _blue.accentDark);
      expect(c.accentFill, _blue.accentDark);
      expect(c.glow.toARGB32() >>> 24, 0x8C);
      expect(
        c.glow.toARGB32() & 0xFFFFFF,
        _blue.accentDark.toARGB32() & 0xFFFFFF,
      );
    });

    test('leaves every other token alone', () {
      final c = themeWithAccent(
        OffbeatTheme.dark,
        _blue,
      ).extension<OffbeatColors>()!;
      expect(
        _tokens(
          c.copyWith(
            accentFill: OffbeatColors.dark.accentFill,
            glow: OffbeatColors.dark.glow,
          ),
        ),
        _tokens(OffbeatColors.dark),
      );
    });
  });

  group('AnimatedAccent', () {
    testWidgets('shows the first palette at once', (tester) async {
      final seen = <ThemeData>[];
      await tester.pumpWidget(_host(_blue, seen));
      expect(seen.last.colorScheme.primary, _blue.accentDark);
    });

    testWidgets('cross-fades over 600 ms on a palette change', (tester) async {
      final seen = <ThemeData>[];
      await tester.pumpWidget(_host(AccentPalette.fallback, seen));
      await tester.pumpWidget(_host(_blue, seen));
      expect(seen.last.colorScheme.primary, AccentPalette.fallback.accentDark);

      await tester.pump(const Duration(milliseconds: 300));
      expect(
        seen.last.extension<AccentPalette>(),
        AccentPalette.fallback.lerp(_blue, 0.5),
      );

      await tester.pump(const Duration(milliseconds: 299));
      expect(seen.last.colorScheme.primary, isNot(_blue.accentDark));

      await tester.pump(const Duration(milliseconds: 1));
      expect(seen.last.extension<AccentPalette>(), _blue);
      expect(seen.last.colorScheme.primary, _blue.accentDark);
      expect(seen.last.extension<OffbeatColors>()!.glow, _blue.glow);
    });

    testWidgets('fades in 120 ms with reduce motion', (tester) async {
      final seen = <ThemeData>[];
      await tester.pumpWidget(
        _host(AccentPalette.fallback, seen, reduceMotion: true),
      );
      await tester.pumpWidget(_host(_blue, seen, reduceMotion: true));

      await tester.pump(const Duration(milliseconds: 60));
      expect(
        seen.last.extension<AccentPalette>(),
        AccentPalette.fallback.lerp(_blue, 0.5),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(seen.last.extension<AccentPalette>(), _blue);
    });

    testWidgets('durationOf follows the reduce-motion setting', (tester) async {
      late Duration normal;
      late Duration reduced;
      await tester.pumpWidget(
        Column(
          children: [
            MediaQuery(
              data: const MediaQueryData(),
              child: Builder(
                builder: (context) {
                  normal = AnimatedAccent.durationOf(context);
                  return const SizedBox();
                },
              ),
            ),
            MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Builder(
                builder: (context) {
                  reduced = AnimatedAccent.durationOf(context);
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      );
      expect(normal, OffbeatMotion.colour);
      expect(normal, const Duration(milliseconds: 600));
      expect(reduced, OffbeatMotion.micro);
      expect(reduced, const Duration(milliseconds: 120));
    });

    testWidgets('follows the surrounding theme brightness', (tester) async {
      final seen = <ThemeData>[];
      await tester.pumpWidget(_host(_blue, seen, theme: OffbeatTheme.light));
      expect(seen.last.colorScheme.primary, _blue.accentLight);
    });
  });

  group('AccentPalette', () {
    test('lerp ends at both palettes', () {
      final f = AccentPalette.fallback;
      expect(f.lerp(_blue, 0), f);
      expect(f.lerp(_blue, 1), _blue);
      expect(f.lerp(null, 0.5), f);
    });

    test('copyWith replaces only what is given', () {
      final f = AccentPalette.fallback;
      final c = f.copyWith(glow: _blue.glow);
      expect(c.glow, _blue.glow);
      expect(c.copyWith(glow: f.glow), f);
    });

    test('equality and hash', () {
      final again = paletteFromSeed(fromHex('#2B3FD6').toARGB32());
      expect(again, _blue);
      expect(again.hashCode, _blue.hashCode);
      expect(_blue, isNot(AccentPalette.fallback));
      expect(_blue.toString(), contains('AccentPalette(dark: #'));
    });
  });
}
