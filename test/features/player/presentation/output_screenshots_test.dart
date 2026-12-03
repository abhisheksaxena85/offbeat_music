// WI-044 comparison screenshots: Car mode against `B-S40-CarMode` (the same
// track at 1:24 of 3:42, playing, "Night Bus to Nowhere" next; no voice
// search, ADR-008), and Output against `B-S37-OutputDevice`
// (Studio Buds connected and in use, the volume at the artboard's 62 %,
// 15 steps → 9 = 60 %), dark, on the artboards' 390 × 844 phone, over Now
// Playing as WI-036's screenshots draw it, under the scrim (the artboard
// draws a lone sleeve behind). No cast rows: Cast is not available in
// tests (WI-063's `cast_output_screenshots_test.dart` draws them).
//
// Always renders (and fails on layout errors). Writes the PNG (2× pixels)
// only when asked:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/player/presentation/output_screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/output_volume_providers.dart';
import 'package:offbeat_music/features/player/data/screen_awake_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/output_volume.dart';
import 'package:offbeat_music/features/player/domain/playback_progress.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/shared/car_mode_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/output_sheet.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_parts.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';

import '../../../design/components/music/support.dart';
import '../../library/presentation/screenshot_support.dart'
    show loadScreenshotFonts, writeScreenshots;
import 'now_playing_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-044';

const _playing = NowPlayingTrack(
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
  artist: 'Mira Solanke',
  album: 'Low Tide Radio',
  duration: Duration(minutes: 4, seconds: 5),
);

const _buds = AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds');

final Override _noNext = nowPlayingNextProvider.overrideWithValue(null);

List<Override> get _overrides => [
  nowPlayingTrackProvider.overrideWithValue(_playing),
  _noNext,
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
  nowPlayingOutputProvider.overrideWithValue(_buds),
  nowPlayingLyricPreviewProvider.overrideWithValue((
    loading: false,
    line: null,
  )),
  nowPlayingWaveformProvider.overrideWithValue(null),
  audioOutputsSourceProvider.overrideWithValue(
    (FakeOutputs()..now = const [AudioOutput.speaker, _buds]).stream,
  ),
  outputVolumeControlProvider.overrideWithValue(
    FakeOutputVolume()..now = const OutputVolume(9, 15),
  ),
];

Future<void> _capture(
  WidgetTester tester,
  String artboard,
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
                child: StudioNowPlayingView(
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
  await _write(tester, key, artboard);
}

/// Car mode (`B-S40`) alone, on the frame's glow.
Future<void> _captureCarMode(WidgetTester tester, String artboard) async {
  debugDisableShadows = false;
  useScreen(tester, artboardPhone);
  final key = GlobalKey();
  await tester.pumpWidget(
    nowPlayingHost(
      RepaintBoundary(
        key: key,
        child: const CarModePage(base: '/x/studio'),
      ),
      overrides: [
        ..._overrides.where((o) => o != _noNext),
        nowPlayingNextProvider.overrideWithValue(_next),
        screenAwakeProvider.overrideWithValue(FakeScreenAwake()),
      ],
      disableAnimations: true,
    ),
  );
  await _write(tester, key, artboard);
}

/// Settles, renders the boundary at [key] (2× pixels) and writes it as
/// [artboard] when asked.
Future<void> _write(WidgetTester tester, GlobalKey key, String artboard) async {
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

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S37-OutputDevice', (tester) async {
    await _capture(
      tester,
      'B-S37-OutputDevice',
      const UpNextAccent(child: OutputSheet()),
    );
    final sheet = find.byType(OutputSheet);
    for (final text in [
      'Play on',
      'This phone',
      'Speaker',
      'Studio Buds',
      'Bluetooth',
    ]) {
      expect(
        find.descendant(of: sheet, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(find.text('Cast'), findsNothing);
  });

  testWidgets('B-S40-CarMode', (tester) async {
    await _captureCarMode(tester, 'B-S40-CarMode');
    for (final text in [
      'Car mode',
      'Salt in the Wiring',
      'Mira Solanke',
      'Like',
      'Up next',
      'Night Bus to Nowhere',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('Say a song'), findsNothing); // ADR-008
  });
}
