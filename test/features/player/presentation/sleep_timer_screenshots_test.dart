// WI-038 comparison screenshots of Track options against
// `A-S34-TrackOptions` / `B-S34-TrackOptions` (the song "Harbour Lights,
// Off" by Mira Solanke) and of the sleep timer against
// `A-S36-SleepTimer` / `B-S36-SleepTimer` (the prototype's state: 30 min
// picked, "Music stops in 30 min"; Studio's Custom 25 min, Fade out on),
// dark, on the artboards' 390 × 844 phone. Both sheets sit over Now
// Playing as WI-036's screenshots draw it, under the scrim (the S-34
// artboard draws the Album page behind, the S-36 one a lone sleeve).
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/player/presentation/sleep_timer_screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_options.dart';
import 'package:offbeat_music/features/player/data/sleep_timer_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/playback_progress.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/domain/sleep_timer_state.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/shared/sleep_timer_sheet.dart';
import 'package:offbeat_music/features/player/presentation/simple/simple_now_playing_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/music/support.dart';
import '../../library/presentation/screenshot_support.dart'
    show loadScreenshotFonts, writeScreenshots;
import 'now_playing_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-038';

const _playing = NowPlayingTrack(
  id: 'ms:1',
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  album: 'Low Tide Radio',
  duration: Duration(minutes: 3, seconds: 42),
  sleeve: SampleSleeve('lowtide', pixels: 640),
);

final _song = Track(
  id: MediaId.mediaStore(3),
  uri: 'content://media/external/audio/media/3',
  title: 'Harbour Lights, Off',
  artist: 'Mira Solanke',
  artistId: MediaId.mediaStore(1),
  album: 'Low Tide Radio',
  albumId: MediaId.mediaStore(101),
  duration: const Duration(minutes: 3, seconds: 18),
  dateAdded: DateTime.utc(2026),
  dateModified: DateTime.utc(2026),
);

final _countdown = SleepTimerCountdown(
  endsAt: DateTime.utc(2026, 12, 2, 23, 30),
  length: const Duration(minutes: 30),
);

List<Override> get _overrides => [
  nowPlayingTrackProvider.overrideWithValue(_playing),
  nowPlayingNextProvider.overrideWithValue(null),
  nowPlayingLibraryTrackProvider.overrideWith((ref) async => null),
  nowPlayingSourceProvider.overrideWithValue(
    NowPlayingAlbumSource(_playing.album, null),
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
  nowPlayingQualityProvider.overrideWithValue(null),
  nowPlayingOutputProvider.overrideWithValue(
    const AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds'),
  ),
  nowPlayingLyricPreviewProvider.overrideWithValue((
    loading: false,
    line: null,
  )),
  nowPlayingWaveformProvider.overrideWithValue(null),
  trackOptionsTrackProvider(_song.id.value).overrideWith((ref) async => _song),
  isLikedProvider(_song.id).overrideWith((ref) => Stream.value(false)),
  albumArtworkImagesProvider.overrideWithValue(null),
  sleepTimerStateProvider.overrideWith((ref) => Stream.value(_countdown)),
  sleepTimerRemainingProvider.overrideWith(
    (ref) => Stream.value(const Duration(minutes: 30)),
  ),
  sleepTimerCustomMinutesSettingProvider.overrideWithValue(25),
  sleepTimerFadeOutSettingProvider.overrideWithValue(true),
];

Future<void> _capture(
  WidgetTester tester,
  String artboard,
  AppMode mode,
  Widget sheet,
) async {
  debugDisableShadows = false;
  useScreen(tester, artboardPhone);
  final key = GlobalKey();
  final navigation = NowPlayingNavigation(
    close: () {},
    openUpNext: () {},
    openSleepTimer: () {},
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
                        track: _playing,
                        navigation: navigation,
                      )
                    : StudioNowPlayingView(
                        track: _playing,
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
                child: Material(type: MaterialType.transparency, child: sheet),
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

TrackOptionsSheet _options(AppMode mode) => TrackOptionsSheet(
  mode: mode,
  trackId: _song.id.value,
  navigation: TrackOptionsNavigation(
    close: () {},
    addToPlaylist: () {},
    openAlbum: (_) {},
    openArtist: (_) {},
    openSleepTimer: () {},
    openTrackInfo: mode == AppMode.studio ? () {} : null,
    openTagEditor: mode == AppMode.studio ? () {} : null,
  ),
);

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('A-S34-TrackOptions', (tester) async {
    await _capture(
      tester,
      'A-S34-TrackOptions',
      AppMode.simple,
      _options(AppMode.simple),
    );
    expect(find.text('Harbour Lights, Off'), findsOneWidget);
    expect(find.text('Sleep timer'), findsOneWidget);
    expect(find.text('Track info'), findsNothing);
  });

  testWidgets('B-S34-TrackOptions', (tester) async {
    await _capture(
      tester,
      'B-S34-TrackOptions',
      AppMode.studio,
      _options(AppMode.studio),
    );
    expect(find.text('Edit tags'), findsOneWidget);
    expect(find.text('Download'), findsNothing);
  });

  testWidgets('A-S36-SleepTimer', (tester) async {
    await _capture(
      tester,
      'A-S36-SleepTimer',
      AppMode.simple,
      const SleepTimerSheet(mode: AppMode.simple),
    );
    expect(
      find.descendant(
        of: find.byType(SleepTimerSheet),
        matching: find.text('Music stops in 30 min'),
      ),
      findsOneWidget,
    );
    expect(find.text('Custom'), findsNothing);
  });

  testWidgets('B-S36-SleepTimer', (tester) async {
    await _capture(
      tester,
      'B-S36-SleepTimer',
      AppMode.studio,
      const SleepTimerSheet(mode: AppMode.studio),
    );
    expect(find.text('25 min'), findsOneWidget);
    expect(find.text('Fade out'), findsOneWidget);
  });
}
