// WI-060 AC1: comparison render of `B-S39-Visualizer` with fixed frames —
// the real page on the artboard's 390 × 844 phone (54 px status bar, 34 px
// home indicator), "Salt in the Wiring" by Mira Solanke playing, the Low
// Tide accent and glow, and a fixed spectrum whose 24 bands give the
// artboard's own bar heights (its generator: 90 + 210 · sin · (0.55 + 0.45
// · rnd), the seeded `rnd` of `s_studio.js`). The bar heights are checked
// against the artboard's to 1 px. Dark and light.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/player/presentation/visualizer_screenshots_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/data/screen_awake_providers.dart';
import 'package:offbeat_music/features/player/domain/spectrum.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_bars.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_motion.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_page.dart';

import '../../../design/components/music/support.dart';
import '../../library/presentation/screenshot_support.dart'
    show loadScreenshotFonts, writeScreenshots;
import 'now_playing_support.dart';

const String _directory =
    'docs/features/FEAT-004-studio-extras/screenshots/WI-060';

const double _homeIndicator = 34;

/// The artboard's 24 bar heights (`s_studio.js` `visualizer()`).
List<int> artboardHeights() {
  var s = 11;
  double rnd() {
    s = (s * 16807) % 2147483647;
    return (s % 1000) / 1000;
  }

  return [
    for (var i = 0; i < 24; i++)
      () {
        final h =
            90 +
            (210 * math.sin((i + 0.5) / 24 * math.pi) * (0.55 + 0.45 * rnd()))
                .round();
        // The opacity, the animation's length and delay.
        rnd();
        rnd();
        rnd();
        return h;
      }(),
  ];
}

/// A spectrum of 3 minutes whose every frame draws [heights].
Spectrum _fixedFrames(List<int> heights) {
  const top = VisualizerBars.maxBarHeight - VisualizerBars.restHeight;
  final frame = [
    for (final h in heights)
      (math.pow(
                (h - VisualizerBars.restHeight) / top,
                1 / VisualizerMotion.contrast,
              ) *
              255)
          .round(),
  ];
  const frames = 180 * Spectrum.framesPerSecond;
  return Spectrum(
    frames,
    Uint8List.fromList([for (var k = 0; k < frames; k++) ...frame]),
  );
}

Future<void> _capture(WidgetTester tester, {required bool dark}) async {
  debugDisableShadows = false;
  useScreen(tester, artboardPhone);
  final heights = artboardHeights();
  final start = DateTime.utc(2026, 12, 3, 9);
  var now = start;
  final key = GlobalKey();
  await tester.pumpWidget(
    nowPlayingHost(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: artboardStatusBar),
            viewPadding: const EdgeInsets.only(
              top: artboardStatusBar,
              bottom: _homeIndicator,
            ),
          ),
          child: RepaintBoundary(
            key: key,
            child: const VisualizerPage(base: '/x/studio'),
          ),
        ),
      ),
      dark: dark,
      overrides: [
        nowPlayingTrackProvider.overrideWithValue(
          const NowPlayingTrack(
            id: 'ms:1',
            title: 'Salt in the Wiring',
            artist: 'Mira Solanke',
            album: 'Low Tide Radio',
            duration: Duration(minutes: 3),
            sleeve: SampleSleeve('lowtide', pixels: 640),
          ),
        ),
        nowPlayingPlayingProvider.overrideWithValue(true),
        nowPlayingAccentProvider.overrideWithValue(lowTide),
        visualizerFeedProvider.overrideWithValue(
          VisualizerFeed(
            updatePosition: const Duration(seconds: 84),
            updateTime: start,
            playing: true,
            advancing: true,
            duration: const Duration(minutes: 3),
            spectrum: _fixedFrames(heights),
          ),
        ),
        playbackClockProvider.overrideWithValue(PlaybackClock(now: () => now)),
        screenAwakeProvider.overrideWithValue(FakeScreenAwake()),
      ],
    ),
  );
  // The bars rise to the fixed frames (playing: frames keep coming, so
  // they are pumped one by one).
  for (var i = 0; i < 90; i++) {
    now = now.add(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump(const Duration(milliseconds: 16));
  expect(tester.takeException(), isNull);

  // Each bar as tall as the artboard's, to 1 px.
  final levels = tester
      .state<VisualizerBarsState>(find.byType(VisualizerBars))
      .motion
      .levels;
  final area = tester.getSize(find.byType(VisualizerBars)).height;
  for (var b = 0; b < 24; b++) {
    expect(
      VisualizerBars.heightOf(levels[b], area),
      closeTo(heights[b], 1),
      reason: 'bar $b',
    );
  }

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final png = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  debugDisableShadows = true;
  expect(png, isNotEmpty);
  if (writeScreenshots) {
    Directory(_directory).createSync(recursive: true);
    final name = dark ? 'B-S39-Visualizer' : 'B-S39-Visualizer-light';
    File('$_directory/$name.png').writeAsBytesSync(png!);
  }
}

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S39-Visualizer', (tester) => _capture(tester, dark: true));

  testWidgets(
    'B-S39-Visualizer, light',
    (tester) => _capture(tester, dark: false),
  );
}
