// WI-036: the waveform seek (Studio's Now Playing, B-S30), the sleeve Hero
// (moved from lib/app/placeholder_pages.dart; the flight itself is tested
// by the shells' tests) and the play / pause button at Now Playing's size.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/artwork.dart';
import 'package:offbeat_music/design/components/music/dock_parts.dart';
import 'package:offbeat_music/design/components/music/seek_bar.dart';
import 'package:offbeat_music/design/components/music/sleeve_hero.dart';

import '../controls/harness.dart';
import 'support.dart';

void main() {
  group('OffbeatSleeveHero', () {
    testWidgets('a Hero on the Now Playing tag around the large sleeve', (
      tester,
    ) async {
      await pumpControl(
        tester,
        const OffbeatSleeveHero(
          image: TestImage(Color(0xFF336699)),
          size: 310,
          semanticLabel: 'Album cover: Low Tide',
        ),
        theme: accentTheme(),
      );
      final hero = tester.widget<Hero>(find.byType(Hero));
      expect(hero.tag, nowPlayingSleeveTag);
      expect(tester.getSize(find.byType(OffbeatArtwork)), const Size(310, 310));
      expect(find.bySemanticsLabel('Album cover: Low Tide'), findsOneWidget);
      expect(tester.widget<HeroMode>(find.byType(HeroMode)).enabled, isTrue);
    });

    testWidgets('reduce motion: no flight', (tester) async {
      await pumpControl(
        tester,
        const OffbeatSleeveHero(image: null, size: 280),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(tester.widget<HeroMode>(find.byType(HeroMode)).enabled, isFalse);
    });
  });

  group('OffbeatPlayPauseButton at Now Playing size', () {
    Future<void> pump(WidgetTester tester, {required bool playing}) =>
        pumpControl(
          tester,
          Center(
            child: OffbeatPlayPauseButton(
              playing: playing,
              onPressed: () {},
              playLabel: 'Play',
              pauseLabel: 'Pause',
              diameter: 76,
              glyphSize: 30,
              squaredRadius: 24,
            ),
          ),
          theme: accentTheme(),
        );

    double radius(WidgetTester tester) {
      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      final shape =
          (container.decoration! as ShapeDecoration).shape
              as RoundedRectangleBorder;
      return (shape.borderRadius as BorderRadius).topLeft.x;
    }

    testWidgets('76 px: round while playing, 24 px corners when paused', (
      tester,
    ) async {
      await pump(tester, playing: true);
      expect(
        tester.getSize(find.byType(AnimatedContainer).first),
        const Size(76, 76),
      );
      expect(radius(tester), 38);
      await pump(tester, playing: false);
      await tester.pumpAndSettle();
      expect(radius(tester), 24);
    });

    testWidgets('the docks keep 44 px, 20 px glyph, 14 px corners', (
      tester,
    ) async {
      await pumpControl(
        tester,
        Center(
          child: OffbeatPlayPauseButton(
            playing: false,
            onPressed: () {},
            playLabel: 'Play',
            pauseLabel: 'Pause',
          ),
        ),
        theme: accentTheme(),
      );
      expect(
        tester.getSize(find.byType(AnimatedContainer).first),
        const Size(44, 44),
      );
      expect(radius(tester), 14);
    });
  });

  group('OffbeatSeekBar.waveform', () {
    final levels = [for (var i = 0; i < 700; i++) (i % 70) / 69];
    const length = Duration(minutes: 5);

    Future<List<Duration>> pump(
      WidgetTester tester, {
      List<double>? waveform,
      Duration position = const Duration(minutes: 1),
    }) async {
      final ends = <Duration>[];
      await pumpControl(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 350,
            child: OffbeatSeekBar.waveform(
              waveform: waveform,
              position: position,
              duration: length,
              onChangeEnd: ends.add,
            ),
          ),
        ),
        theme: accentTheme(),
      );
      return ends;
    }

    testWidgets('B-S30 layout: a 44 px band, times 6 below, the target 2 '
        'above; the same with the plain bar before the waveform', (
      tester,
    ) async {
      for (final waveform in [null, levels]) {
        await pump(tester, waveform: waveform);
        final size = tester.getSize(find.byType(OffbeatSeekBar));
        expect(size.width, 350);
        expect(
          size.height,
          OffbeatSeekBar.waveformOverhang +
              OffbeatSeekBar.waveformBand +
              OffbeatSeekBar.waveformTimesGap +
              14,
          reason: waveform == null ? 'plain bar' : 'waveform',
        );
        expect(find.text('1:00'), findsOneWidget);
        expect(find.text('5:00'), findsOneWidget);
      }
      expect(OffbeatSeekBar.waveformOverhang, 2);
    });

    test('70 bars across 350 px, 4 to 40 px tall, the loudest level of each '
        'share', () {
      final heights = waveformBarHeights(levels, 350);
      expect(heights, hasLength(OffbeatSeekBar.waveformBars));
      expect(heights.reduce((a, b) => a < b ? a : b), greaterThanOrEqualTo(4));
      expect(heights.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(40));
      expect(waveformBarHeights([0, 0, 0], 350).toSet(), {4.0});
      expect(waveformBarHeights([1], 350).toSet(), {40.0});
      expect(waveformBarHeights(levels, 2), isEmpty);
    });

    testWidgets('a tap seeks where it lands (waveform or plain bar)', (
      tester,
    ) async {
      for (final waveform in [null, levels]) {
        final ends = await pump(tester, waveform: waveform);
        final rect = tester.getRect(find.byType(OffbeatSeekBar));
        await tester.tapAt(Offset(rect.left + 350 * 0.25, rect.top + 24));
        await tester.pump();
        expect(ends.single.inSeconds, closeTo(75, 1));
      }
    });

    testWidgets('read as the same slider', (tester) async {
      await pump(tester, waveform: levels);
      expect(find.bySemanticsLabel('Position in track'), findsOneWidget);
    });
  });
}
