// AC3: the eight type styles render with the specified width axis; size,
// weight, line height and the `wdth` variation of each are checked.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

const _fontAsset = 'assets/fonts/BricolageGrotesque-Variable.ttf';

/// design-direction.md §3: role, size, line, width, weight, and the theme
/// slot each role is mapped to.
typedef _Spec = ({
  String role,
  double size,
  double line,
  double width,
  FontWeight weight,
  TextStyle? Function(TextTheme) slot,
});

final List<_Spec> _specs = [
  (
    role: 'display-xl',
    size: 44,
    line: 44,
    width: 75,
    weight: FontWeight.w800,
    slot: (t) => t.displayLarge,
  ),
  (
    role: 'display-l',
    size: 34,
    line: 36,
    width: 75,
    weight: FontWeight.w800,
    slot: (t) => t.displayMedium,
  ),
  (
    role: 'display-m',
    size: 26,
    line: 28,
    width: 75,
    weight: FontWeight.w700,
    slot: (t) => t.displaySmall,
  ),
  (
    role: 'title',
    size: 20,
    line: 24,
    width: 85,
    weight: FontWeight.w700,
    slot: (t) => t.titleLarge,
  ),
  (
    role: 'body-l',
    size: 16,
    line: 22,
    width: 100,
    weight: FontWeight.w500,
    slot: (t) => t.bodyLarge,
  ),
  (
    role: 'body',
    size: 14,
    line: 20,
    width: 100,
    weight: FontWeight.w400,
    slot: (t) => t.bodyMedium,
  ),
  (
    role: 'label',
    size: 13,
    line: 16,
    width: 100,
    weight: FontWeight.w600,
    slot: (t) => t.labelLarge,
  ),
  (
    role: 'micro',
    size: 11,
    line: 14,
    width: 100,
    weight: FontWeight.w500,
    slot: (t) => t.labelSmall,
  ),
];

double? _axis(TextStyle style, String tag) {
  for (final v in style.fontVariations ?? const <FontVariation>[]) {
    if (v.axis == tag) return v.value;
  }
  return null;
}

void _expectSpec(TextStyle style, _Spec s) {
  expect(style.fontFamily, OffbeatType.fontFamily, reason: s.role);
  expect(style.fontSize, s.size, reason: s.role);
  expect(style.fontWeight, s.weight, reason: s.role);
  expect(
    style.height! * style.fontSize!,
    closeTo(s.line, 1e-9),
    reason: s.role,
  );
  expect(_axis(style, 'wdth'), s.width, reason: s.role);
  // Weight comes from fontWeight; an explicit wght axis would override it.
  expect(_axis(style, 'wght'), isNull, reason: s.role);
}

/// Axis records (tag → min, default, max) from the font's `fvar` table.
Map<String, List<double>> _fvarAxes(ByteData font) {
  final tables = font.getUint16(4);
  for (var i = 0; i < tables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes(
      font.buffer.asUint8List(font.offsetInBytes + rec, 4),
    );
    if (tag != 'fvar') continue;
    final fvar = font.getUint32(rec + 8);
    final axesOffset = font.getUint16(fvar + 4);
    final count = font.getUint16(fvar + 8);
    final size = font.getUint16(fvar + 10);
    double fixed(int at) => font.getInt32(at) / 65536;
    return {
      for (var a = 0; a < count; a++)
        String.fromCharCodes(
          font.buffer.asUint8List(
            font.offsetInBytes + fvar + axesOffset + a * size,
            4,
          ),
        ): [
          fixed(fvar + axesOffset + a * size + 4),
          fixed(fvar + axesOffset + a * size + 8),
          fixed(fvar + axesOffset + a * size + 12),
        ],
    };
  }
  throw StateError('no fvar table');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the scale has the eight roles of §3, in order', () {
    expect(OffbeatType.scale.keys, [for (final s in _specs) s.role]);
  });

  for (final s in _specs) {
    test(
      '${s.role}: ${s.size.toInt()} / ${s.line.toInt()}, width ${s.width.toInt()}, '
      'weight ${s.weight.value}',
      () {
        _expectSpec(OffbeatType.scale[s.role]!, s);
      },
    );
  }

  test('display sizes use −1 % to −2 % letter-spacing; the rest use none', () {
    for (final s in _specs) {
      final style = OffbeatType.scale[s.role]!;
      final em = style.letterSpacing! / style.fontSize!;
      if (s.role.startsWith('display')) {
        expect(em, inInclusiveRange(-0.02, -0.01), reason: s.role);
      } else {
        expect(em, 0, reason: s.role);
      }
    }
  });

  test('optical size follows the font size, within the font\'s 12–96', () {
    for (final s in _specs) {
      expect(
        _axis(OffbeatType.scale[s.role]!, 'opsz'),
        s.size.clamp(12, 96),
        reason: s.role,
      );
    }
  });

  test(
    'tabular figures: micro has them; withTabularFigures adds them once',
    () {
      const tnum = FontFeature.tabularFigures();
      expect(OffbeatType.micro.fontFeatures, contains(tnum));
      expect(OffbeatType.label.fontFeatures, isNull);

      final label = OffbeatType.label.withTabularFigures();
      expect(label.fontFeatures, [tnum]);
      expect(label.withTabularFigures().fontFeatures, [tnum]);
      expect(label.fontSize, OffbeatType.label.fontSize);
    },
  );

  for (final theme in [
    ('dark', OffbeatTheme.dark),
    ('light', OffbeatTheme.light),
  ]) {
    testWidgets('${theme.$1} theme: each style renders with its size, weight, '
        'line height and width axis', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.$2,
          home: Builder(
            builder: (context) {
              final text = Theme.of(context).textTheme;
              return Column(
                children: [
                  for (final s in _specs)
                    Text(s.role, key: ValueKey(s.role), style: s.slot(text)),
                ],
              );
            },
          ),
        ),
      );

      for (final s in _specs) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(ValueKey(s.role)),
            matching: find.byType(RichText),
          ),
        );
        final style = paragraph.text.style!;
        _expectSpec(style, s);
        expect(style.color, theme.$2.colorScheme.onSurface, reason: s.role);
      }
    });
  }

  group('bundled font', () {
    late ByteData font;

    setUpAll(() async {
      font = await rootBundle.load(_fontAsset);
      await (FontLoader(
        OffbeatType.fontFamily,
      )..addFont(Future.value(font))).load();
    });

    test('pubspec declares the family under the name the styles use', () async {
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      final family = manifest.cast<Map<String, dynamic>>().singleWhere(
        (f) => f['family'] == OffbeatType.fontFamily,
      );
      expect((family['fonts'] as List).single['asset'], _fontAsset);
    });

    test('is the variable font with the axes of §3', () {
      final axes = _fvarAxes(font);
      expect(axes['wght']![0], 200);
      expect(axes['wght']![2], 800);
      expect(axes['wdth']![0], 75);
      expect(axes['wdth']![2], 100);
      expect(axes['opsz']![0], 12);
      expect(axes['opsz']![2], 96);
    });

    test(
      'the width axis takes effect: width 75 sets the same text narrower',
      () {
        double widthOf(TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: 'Salt in the Wiring', style: style),
            textDirection: TextDirection.ltr,
          )..layout();
          addTearDown(painter.dispose);
          return painter.width;
        }

        const wide = TextStyle(
          fontFamily: OffbeatType.fontFamily,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          fontVariations: [
            FontVariation('wdth', 100),
            FontVariation('opsz', 34),
          ],
        );
        expect(widthOf(OffbeatType.displayL), lessThan(widthOf(wide) * 0.9));
      },
    );
  });
}
