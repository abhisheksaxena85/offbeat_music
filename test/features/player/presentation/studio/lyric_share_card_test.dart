// WI-049 (AC1): the lyric share card (S-38 `B-S38-LyricShare`) in each of
// its four styles and three formats, rendered through its
// `RepaintBoundary` at 3× to a PNG of the expected size, its corners in the
// style's background; the lines on the card (picked, or three from the line
// sung now); each style's colours from the song's accent; long lines drawn
// smaller, never cut; the phone's text scale left out of the image.
// Fictional lyrics and the design's sample sleeve.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/player/domain/lyric_lines.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyric_share_controller.dart';
import 'package:offbeat_music/features/player/presentation/studio/lyric_share_card.dart';

import '../../../../design/components/controls/harness.dart';
import '../../../../design/components/music/support.dart';
import '../../../library/presentation/screenshot_support.dart'
    show loadScreenshotFonts;

const _lines = [
  'Salt in the wiring, rust in the tune',
  'We keep on dialling for the moon',
  'Low tide radio, play it slow',
];

/// A PNG's width and height, from its IHDR chunk.
(int, int) _pngSize(Uint8List png) {
  final data = ByteData.sublistView(png);
  // Signature (8), chunk length (4), "IHDR" (4), then width and height.
  expect(png.sublist(12, 16), 'IHDR'.codeUnits);
  return (data.getUint32(16), data.getUint32(20));
}

/// The colour of [png]'s pixel at ([x], [y]).
Future<Color> _pixel(Uint8List png, int x, int y) async {
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  try {
    final rgba = (await image.toByteData())!;
    final i = (y * image.width + x) * 4;
    return Color.fromARGB(
      rgba.getUint8(i + 3),
      rgba.getUint8(i),
      rgba.getUint8(i + 1),
      rgba.getUint8(i + 2),
    );
  } finally {
    image.dispose();
    codec.dispose();
  }
}

LyricShareCard _card(
  LyricCardStyle style,
  LyricCardFormat format, {
  List<String> lines = _lines,
}) => LyricShareCard(
  lines: lines,
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  image: const SampleSleeve('lowtide'),
  colors: LyricCardColors.of(style, lowTide),
  wordmark: 'Offbeat',
  format: format,
);

Future<GlobalKey> _pumpCard(
  WidgetTester tester,
  LyricShareCard card, {
  double textScale = 1.0,
}) async {
  final key = GlobalKey();
  await pumpControl(
    tester,
    Align(
      alignment: Alignment.topLeft,
      // Room for the widest card, so it keeps its own size.
      child: OverflowBox(
        alignment: Alignment.topLeft,
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: RepaintBoundary(key: key, child: card),
      ),
    ),
    theme: accentTheme(),
    textScale: textScale,
  );
  await tester.pump();
  return key;
}

Future<Uint8List> _render(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() => LyricShare.render(boundary)))!;
}

void main() {
  setUpAll(loadScreenshotFonts);

  group('formats', () {
    test('the shared image is 3× the card: 1080 × 1350, 1080 × 1080, '
        '1920 × 1080', () {
      expect(LyricCardFormat.pixelRatio, 3);
      expect(LyricCardFormat.portrait.pixels, const Size(1080, 1350));
      expect(LyricCardFormat.square.pixels, const Size(1080, 1080));
      expect(LyricCardFormat.wide.pixels, const Size(1920, 1080));
    });
  });

  group('colours', () {
    test("Sleeve and Reversed come from the song's accent; Night and Paper "
        'are the dark and light themes', () {
      expect(
        LyricCardColors.of(LyricCardStyle.sleeve, lowTide),
        LyricCardColors(lowTide.glow, lowTide.accentDark),
      );
      // Text on the accent is on-accent ink (design-direction §2.2).
      expect(
        LyricCardColors.of(LyricCardStyle.reversed, lowTide),
        LyricCardColors(lowTide.accentDark, lowTide.onAccent),
      );
      expect(
        LyricCardColors.of(LyricCardStyle.night, lowTide),
        LyricCardColors(OffbeatColors.dark.bg, OffbeatColors.dark.text1),
      );
      expect(
        LyricCardColors.of(LyricCardStyle.paper, lowTide),
        LyricCardColors(OffbeatColors.light.bg, OffbeatColors.light.text1),
      );
    });

    test('another song, other Sleeve colours', () {
      // "Night Bus to Nowhere" (design-direction §2.3).
      final other = lowTide.copyWith(
        accentDark: const Color(0xFFAEB8FF),
        glow: const Color(0xFF141A45),
      );
      expect(
        LyricCardColors.of(LyricCardStyle.sleeve, other).background,
        isNot(LyricCardColors.of(LyricCardStyle.sleeve, lowTide).background),
      );
    });
  });

  group('lines', () {
    final synced = LyricLines.lrc(
      [
        '[00:05.00]One',
        '[00:10.00]Two',
        '[00:15.00]',
        '[00:20.00]Three',
        '[00:25.00]Four',
        '[00:30.00]Five',
      ].join('\n'),
    );
    final plain = LyricLines.plain('First\nSecond\nThird\nFourth');

    test('the picked lines, in song order, without breaks', () {
      expect(LyricShare.linesFor(synced, {4, 0, 2}), ['One', 'Four']);
      expect(LyricShare.linesFor(plain, {3, 1}), ['Second', 'Fourth']);
    });

    test('picked indexes outside the lyrics are ignored', () {
      expect(LyricShare.linesFor(plain, {-1, 0, 9}), ['First']);
    });

    test('nothing picked: three lines from the line sung now', () {
      expect(LyricShare.linesFor(synced, {}, current: 1), [
        'Two',
        'Three',
        'Four',
      ]);
      expect(LyricShare.linesFor(synced, {}, current: 4), ['Four', 'Five']);
    });

    test('nothing picked, before the first line or plain lyrics: the first '
        'three', () {
      expect(LyricShare.linesFor(synced, {}), ['One', 'Two', 'Three']);
      expect(LyricShare.linesFor(plain, {}), ['First', 'Second', 'Third']);
    });

    test('no lyrics: no lines', () {
      expect(LyricShare.linesFor(LyricLines.none, {}), isEmpty);
    });
  });

  group('render (AC1)', () {
    for (final style in LyricCardStyle.values) {
      for (final format in LyricCardFormat.values) {
        testWidgets('${style.name}, ${format.name}: a PNG of '
            '${format.pixels.width.toInt()} × '
            '${format.pixels.height.toInt()}', (tester) async {
          final key = await _pumpCard(tester, _card(style, format));
          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byType(LyricShareCard)), format.size);
          final png = await _render(tester, key);
          final (width, height) = _pngSize(png);
          expect(width, format.pixels.width);
          expect(height, format.pixels.height);
          final colors = LyricCardColors.of(style, lowTide);
          final corner = (await tester.runAsync(() => _pixel(png, 2, 2)))!;
          expect(corner, colors.background);
          // The card shows the words, title, artist and wordmark.
          for (final text in [..._lines, 'Salt in the Wiring', 'Offbeat']) {
            expect(find.text(text), findsOneWidget);
          }
          expect(
            tester.widget<Text>(find.text(_lines.first)).style?.color,
            colors.foreground,
          );
        });
      }
    }
  });

  testWidgets('six long lines on a wide card are drawn smaller, not cut', (
    tester,
  ) async {
    final long = [
      for (var i = 1; i <= LyricShare.maxLines; i++)
        'Line $i keeps on going past the edge of the card and on',
    ];
    final key = await _pumpCard(
      tester,
      _card(LyricCardStyle.night, LyricCardFormat.wide, lines: long),
    );
    expect(tester.takeException(), isNull);
    final card = tester.getRect(find.byType(LyricShareCard));
    final last = tester.getRect(find.text(long.last));
    // Scaled into the space above the footer.
    expect(last.bottom, lessThan(card.bottom - LyricShareCard.padding.bottom));
    final (width, height) = _pngSize(await _render(tester, key));
    expect((width, height), (1920, 1080));
  });

  testWidgets("the phone's text scale does not change the card", (
    tester,
  ) async {
    await _pumpCard(
      tester,
      _card(LyricCardStyle.sleeve, LyricCardFormat.portrait),
      textScale: 2.0,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.text(_lines.first)).height,
      lessThanOrEqualTo(36 * 2 + 1),
    );
    final scaler = MediaQuery.textScalerOf(
      tester.element(find.text('Offbeat')),
    );
    expect(scaler, TextScaler.noScaling);
  });

  testWidgets('the card keeps its own text style where none is set around '
      'it', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: _card(LyricCardStyle.sleeve, LyricCardFormat.portrait),
          ),
        ),
      ),
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.text('Offbeat'),
        matching: find.byType(RichText),
      ),
    );
    expect(paragraph.text.style?.decoration, isNot(TextDecoration.underline));
  });

  testWidgets('no artist: the title alone', (tester) async {
    await _pumpCard(
      tester,
      LyricShareCard(
        lines: _lines,
        title: 'Untitled',
        artist: '',
        image: null,
        colors: LyricCardColors.of(LyricCardStyle.paper, lowTide),
        wordmark: 'Offbeat',
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Untitled'), findsOneWidget);
  });
}
