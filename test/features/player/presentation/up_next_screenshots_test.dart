// WI-037 comparison screenshots of Up Next against `A-S32-UpNext` and
// `B-S32-UpNext`, and of Lyrics against `A-S33-Lyrics` and `B-S33-Lyrics`
// (dark; Lyrics: the prototype's ten lines spread over 3:42, at 1:24 on
// "Salt in the wiring, rust in the tune"): the artboards' 390 × 844 phone, Now Playing as in
// WI-036's screenshots (`gen/s_core.js` `nowPlaying`, `gen/data.js`) under
// the scrim, and the sheet open on Up next with the prototype's queue:
// "Salt in the Wiring" playing, then "Night Bus to Nowhere", "Paper
// Lanterns", "Kitchen Dancing" and "Small Hours". The design's sample
// sleeves and the bundled fonts.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/player/presentation/up_next_screenshots_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_quality.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/lyric_lines.dart';
import 'package:offbeat_music/features/player/domain/playback_progress.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyrics_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_parts.dart';
import 'package:offbeat_music/features/player/presentation/simple/simple_now_playing_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/music/support.dart';
import '../../library/presentation/screenshot_support.dart'
    show loadScreenshotFonts, writeScreenshots;
import 'now_playing_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-037';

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

NowPlayingTrack _sample(int id, String title, String artist, String sleeve) =>
    NowPlayingTrack(
      id: 'ms:$id',
      title: title,
      artist: artist,
      album: title,
      duration: const Duration(minutes: 3),
      sleeve: SampleSleeve(sleeve, pixels: 160),
    );

/// The prototype's queue after "Salt in the Wiring" (`QUEUE`).
final _upcoming = [
  const UpNextEntry(1, _next),
  UpNextEntry(2, _sample(3, 'Paper Lanterns', 'The Slow Tuesdays', 'lanterns')),
  UpNextEntry(
    3,
    _sample(4, 'Kitchen Dancing', 'Asha & The Offbeats', 'kitchen'),
  ),
  UpNextEntry(4, _sample(5, 'Small Hours', 'Okonkwo Bell', 'smallhours')),
];

/// `gen/data.js` `LYRICS`, timed as the prototype steps through them
/// (3:42 split into 11 steps).
const _lyrics = [
  'Streetlight hums a single note',
  'I count the beats between',
  'Your voice is static on the line',
  'A station in between',
  'Salt in the wiring, rust in the tune',
  'We keep on dialling for the moon',
  'Low tide radio, play it slow',
  'Let the quiet say what we both know',
  'Harbour lights go one by one',
  'The night is long, the song is done',
];

LyricLines get _lyricLines {
  final step = 222 / (_lyrics.length + 1);
  String tag(double seconds) {
    final cs = (seconds * 100).round();
    final m = cs ~/ 6000;
    final sec = (cs % 6000) ~/ 100;
    final frac = cs % 100;
    String two(int n) => n.toString().padLeft(2, '0');
    return '[${two(m)}:${two(sec)}.${two(frac)}]';
  }

  return LyricLines.lrc(
    [for (var i = 0; i < _lyrics.length; i++) '${tag(step * i)}${_lyrics[i]}']
        .join('\n'),
  );
}

List<Override> get _overrides => [
  lyricsLinesProvider.overrideWithValue(_lyricLines),
  lyricsCurrentLineProvider.overrideWithValue(4),
  upNextEntriesProvider.overrideWithValue(_upcoming),
  upNextSavedQueuesProvider.overrideWithValue(const []),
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
  UpNextTab tab = UpNextTab.upNext,
}) async {
  debugDisableShadows = false;
  useScreen(tester, artboardPhone);
  final key = GlobalKey();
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
        child: Builder(
          builder: (context) => Stack(
            children: [
              NowPlayingFrame(
                child: mode == AppMode.simple
                    ? SimpleNowPlayingView(
                        track: _track,
                        navigation: navigation,
                      )
                    : StudioNowPlayingView(
                        track: _track,
                        navigation: navigation,
                      ),
              ),
              Positioned.fill(
                child: ColoredBox(
                  color: Theme.of(context).extension<OffbeatColors>()!.scrim,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Material(
                  type: MaterialType.transparency,
                  child: UpNextSheet(
                    mode: mode,
                    tab: tab,
                    navigation: UpNextNavigation(
                      openSleepTimer: () {},
                      openLyricShare: () {},
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      overrides: _overrides,
      disableAnimations: true,
    ),
  );
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(tester.getTopLeft(find.byType(UpNextSheetFrame)).dy, 118);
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

  testWidgets('A-S32-UpNext', (tester) async {
    await _capture(tester, 'A-S32-UpNext', AppMode.simple);
    expect(find.text('Next up'), findsOneWidget);
    expect(find.text('Save queue'), findsNothing);
  });

  testWidgets('A-S33-Lyrics', (tester) async {
    await _capture(
      tester,
      'A-S33-Lyrics',
      AppMode.simple,
      tab: UpNextTab.lyrics,
    );
    expect(find.text('Salt in the wiring, rust in the tune'), findsOneWidget);
    expect(find.text('Share lines'), findsNothing);
  });

  testWidgets('B-S33-Lyrics', (tester) async {
    await _capture(
      tester,
      'B-S33-Lyrics',
      AppMode.studio,
      tab: UpNextTab.lyrics,
    );
    expect(find.text('Share lines'), findsOneWidget);
    expect(find.text('Translate'), findsNothing);
  });

  testWidgets('B-S32-UpNext', (tester) async {
    await _capture(tester, 'B-S32-UpNext', AppMode.studio);
    expect(find.text('Save queue'), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);
  });
}
