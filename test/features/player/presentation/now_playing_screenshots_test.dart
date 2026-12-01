// WI-036 comparison screenshots of Now Playing against `A-S30-NowPlaying`,
// `B-S30-NowPlaying` (dark) and `A-S76b-LightNowPlaying`,
// `B-S76b-LightNowPlaying` (light): the artboards' 390 × 844 phone (54 px
// status bar), the real layouts with the artboards' sample content
// (`gen/s_core.js` `nowPlaying`, `gen/data.js`): "Salt in the Wiring" by
// Mira Solanke from "Low Tide Radio" at 1:24 of 3:42, playing, not liked,
// shuffle and repeat off, "Night Bus to Nowhere" by Juno Varela next, the
// Low Tide accent; Studio adds "FLAC 24-bit / 96 kHz", "Studio Buds", the
// lyric line the prototype shows at 1:24 and the generator's own waveform
// bars. The design's sample sleeves and the bundled fonts.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/player/presentation/now_playing_screenshots_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_quality.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/playback_progress.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/simple/simple_now_playing_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/music/support.dart';
import '../../library/presentation/screenshot_support.dart'
    show loadScreenshotFonts, writeScreenshots;
import 'now_playing_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-036';

const _track = NowPlayingTrack(
  id: 'ms:1',
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  album: 'Low Tide Radio',
  duration: Duration(minutes: 3, seconds: 42),
  sleeve: SampleSleeve('lowtide', pixels: 640),
);

const _next = NowPlayingTrack(
  id: 'ms:2',
  title: 'Night Bus to Nowhere',
  artist: 'Juno Varela',
  album: 'Night Bus to Nowhere',
  duration: Duration(minutes: 4, seconds: 12),
  sleeve: SampleSleeve('nightbus', pixels: 640),
);

/// `gen/s_core.js` `waveform(70)`: the artboard's bar heights (4–40 px) as
/// levels the seek draws back at the same heights.
List<double> _artboardWaveform() {
  const n = 70;
  var s = 7;
  return [
    for (var i = 0; i < n; i++)
      () {
        s = (s * 16807) % 2147483647;
        final env = 0.35 + 0.65 * math.pow(math.sin(i / n * math.pi), 0.6);
        final h = math.max(
          4,
          ((0.25 + 0.75 * ((s % 1000) / 1000)) * 40 * env).round(),
        );
        return (h - 4) / 36;
      }(),
  ];
}

List<Override> get _overrides => [
  nowPlayingTrackProvider.overrideWithValue(_track),
  nowPlayingNextProvider.overrideWithValue(_next),
  nowPlayingLibraryTrackProvider.overrideWith((ref) async => null),
  // The artboards draw the track's album under "Playing from".
  nowPlayingSourceProvider.overrideWithValue(
    NowPlayingAlbumSource(_track.album, null),
  ),
  nowPlayingLikedProvider.overrideWithValue(false),
  nowPlayingPlayingProvider.overrideWithValue(true),
  nowPlayingModesProvider.overrideWithValue((
    shuffle: false,
    repeat: RepeatMode.off,
  )),
  nowPlayingProgressProvider.overrideWithValue(
    const PlaybackProgress(
      position: Duration(seconds: 84),
      duration: Duration(minutes: 3, seconds: 42),
    ),
  ),
  nowPlayingAccentProvider.overrideWithValue(lowTide),
  nowPlayingQualityProvider.overrideWithValue(
    const NowPlayingQuality(
      AudioQuality(AudioFormat.flac, bitDepth: 24),
      sampleRate: 96000,
    ),
  ),
  nowPlayingOutputProvider.overrideWithValue(
    const AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds'),
  ),
  nowPlayingLyricPreviewProvider.overrideWithValue((
    loading: false,
    line: 'Salt in the wiring, rust in the tune',
  )),
  nowPlayingWaveformProvider.overrideWithValue(_artboardWaveform()),
];

Future<void> _capture(
  WidgetTester tester,
  String artboard,
  AppMode mode, {
  required bool dark,
}) async {
  debugDisableShadows = false;
  useScreen(tester, artboardPhone);
  final key = GlobalKey();
  // Every link enabled, as in the app (a missing one draws disabled).
  final navigation = NowPlayingNavigation(
    close: () {},
    openSource: () {},
    openArtist: () {},
    moreOptions: () {},
    openUpNext: () {},
    openLyrics: () {},
    openTrackInfo: () {},
    openOutput: () {},
    openSleepTimer: () {},
    openEqualizer: () {},
  );
  await tester.pumpWidget(
    nowPlayingHost(
      RepaintBoundary(
        key: key,
        child: NowPlayingFrame(
          child: mode == AppMode.simple
              ? SimpleNowPlayingView(track: _track, navigation: navigation)
              : StudioNowPlayingView(track: _track, navigation: navigation),
        ),
      ),
      overrides: _overrides,
      dark: dark,
      disableAnimations: true,
    ),
  );
  // Let the sample sleeves decode.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(tester.getTopLeft(find.byType(NowPlayingTransport)).dy, 600);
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
    File('$_directory/$artboard.png').writeAsBytesSync(png!);
  }
}

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('A-S30-NowPlaying', (tester) async {
    await _capture(tester, 'A-S30-NowPlaying', AppMode.simple, dark: true);
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Night Bus to Nowhere, Juno Varela'), findsOneWidget);
  });

  testWidgets('B-S30-NowPlaying', (tester) async {
    await _capture(tester, 'B-S30-NowPlaying', AppMode.studio, dark: true);
    expect(find.text('FLAC 24-bit / 96 kHz'), findsOneWidget);
    expect(find.text('Studio Buds'), findsOneWidget);
    final lyric = tester.widget<Text>(
      find.text('Salt in the wiring, rust in the tune'),
    );
    expect(lyric.style!.color, OffbeatColors.dark.text1);
    final album = tester.widget<Text>(find.text('Low Tide Radio'));
    expect(album.style!.color, OffbeatColors.dark.text1);
  });

  testWidgets('A-S76b-LightNowPlaying', (tester) async {
    await _capture(
      tester,
      'A-S76b-LightNowPlaying',
      AppMode.simple,
      dark: false,
    );
  });

  testWidgets('B-S76b-LightNowPlaying', (tester) async {
    await _capture(
      tester,
      'B-S76b-LightNowPlaying',
      AppMode.studio,
      dark: false,
    );
  });

  test('the generator\'s waveform comes back at its bar heights', () {
    final levels = _artboardWaveform();
    expect(levels, hasLength(70));
    expect(levels.every((l) => l >= 0 && l <= 1), isTrue);
    expect(OffbeatTheme.dark.brightness, Brightness.dark);
  });
}
