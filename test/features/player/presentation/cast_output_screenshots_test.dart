// WI-063 comparison screenshots (AC1): Output with Cast devices against
// `B-S37-OutputDevice`, rendered with fake devices: the artboard's state
// (Studio Buds in use, "Living room" a Wi-Fi speaker, "Kitchen display" a
// Cast screen, the volume at 62 %, 15 steps → 9 = 60 %), dark and light;
// then the Cast states the artboard does not draw: casting (connected,
// checked, the device's own volume, the chip naming it), connecting,
// searching, none found, the Nearby devices reason, refused, lost; and Car
// mode while casting (`B-S40`). 390 × 844 over Now Playing under the scrim,
// as WI-044's screenshots.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/player/presentation/cast_output_screenshots_test.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/cast_providers.dart';
import 'package:offbeat_music/features/player/data/output_volume_providers.dart';
import 'package:offbeat_music/features/player/data/screen_awake_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/cast.dart';
import 'package:offbeat_music/features/player/domain/output_volume.dart';
import 'package:offbeat_music/features/player/domain/playback_progress.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/presentation/shared/car_mode_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/cast_picker_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/shared/output_sheet.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_parts.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';

import '../../../design/components/music/support.dart';
import '../../library/presentation/screenshot_support.dart'
    show loadScreenshotFonts, writeScreenshots;
import '../support/fake_cast_service.dart';
import 'now_playing_support.dart';

const String _directory =
    'docs/features/FEAT-004-studio-extras/screenshots/WI-063';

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
const _speaker = CastDevice(id: 'sp', name: 'Living room', model: 'Nest Audio');
const _display = CastDevice(
  id: 'kd',
  name: 'Kitchen display',
  model: 'Google Nest Hub',
);

/// The sheet's Cast state for one screenshot.
final class _Scene {
  const _Scene({
    this.found = const [_speaker, _display],
    this.connectTo,
    this.holdConnecting = false,
    this.picker = const CastPickerState(),
    this.problem,
  });

  final List<CastDevice> found;
  final CastDevice? connectTo;
  final bool holdConnecting;
  final CastPickerState picker;
  final CastProblem? problem;
}

final class _Picker extends CastPickerController {
  _Picker(this.fixed);

  final CastPickerState fixed;

  @override
  CastPickerState build() => fixed;
}

final class _Problem extends CastProblems {
  _Problem(this.fixed);

  final CastProblem? fixed;

  @override
  CastProblem? build() => fixed;
}

Future<List<Override>> _overrides(_Scene scene, {NowPlayingTrack? next}) async {
  final cast = FakeCastService()
    ..found = scene.found
    ..receiverVolume = 0.5
    ..holdConnecting = scene.holdConnecting;
  addTearDown(() => unawaited(cast.dispose()));
  final target = scene.connectTo;
  if (target != null) await cast.connect(target);
  return [
    nowPlayingTrackProvider.overrideWithValue(_playing),
    nowPlayingNextProvider.overrideWithValue(next),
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
    castServiceProvider.overrideWithValue(cast),
    castDevicesProvider.overrideWith(
      (ref) => ref.watch(castServiceProvider).devices(),
    ),
    castPickerControllerProvider.overrideWith(() => _Picker(scene.picker)),
    castProblemsProvider.overrideWith(() => _Problem(scene.problem)),
  ];
}

Future<void> _capture(
  WidgetTester tester,
  String name,
  _Scene scene, {
  bool dark = true,
}) async {
  debugDisableShadows = false;
  useScreen(tester, artboardPhone);
  final key = GlobalKey();
  final navigation = NowPlayingNavigation(
    close: () {},
    openUpNext: () {},
    openSleepTimer: () {},
  );
  final overrides = await _overrides(scene);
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
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Material(
                  type: MaterialType.transparency,
                  child: UpNextAccent(child: OutputSheet()),
                ),
              ),
            ],
          ),
        ),
      ),
      overrides: overrides,
      dark: dark,
      disableAnimations: true,
    ),
  );
  await _write(tester, key, name);
}

/// Settles, renders the boundary at [key] (2× pixels) and writes it as
/// [name] when asked.
Future<void> _write(WidgetTester tester, GlobalKey key, String name) async {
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
    File('$_directory/$name.png').writeAsBytesSync(png!);
  }
}

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(OutputSheet), matching: find.text(text));

void main() {
  setUpAll(loadScreenshotFonts);

  for (final dark in [true, false]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('B-S37-OutputDevice with Cast devices, $theme', (tester) async {
      await _capture(
        tester,
        'B-S37-OutputDevice-cast-$theme',
        const _Scene(),
        dark: dark,
      );
      for (final text in [
        'Play on',
        'This phone',
        'Studio Buds',
        'Living room',
        'Wi-Fi speaker',
        'Kitchen display',
        'Cast',
      ]) {
        expect(_inSheet(text), findsOneWidget, reason: text);
      }
    });
  }

  testWidgets('casting: connected', (tester) async {
    await _capture(
      tester,
      'S-37-casting-connected-dark',
      const _Scene(connectTo: _display),
    );
    expect(_inSheet('Connected'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('StudioNowPlayingChips.output')),
        matching: find.text('Kitchen display'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('casting: connecting', (tester) async {
    await _capture(
      tester,
      'S-37-casting-connecting-dark',
      const _Scene(connectTo: _speaker, holdConnecting: true),
    );
    expect(_inSheet('Connecting…'), findsOneWidget);
  });

  testWidgets('searching', (tester) async {
    await _capture(tester, 'S-37-cast-searching-dark', const _Scene(found: []));
    expect(_inSheet('Looking for Cast devices on your Wi-Fi…'), findsOneWidget);
  });

  testWidgets('none found', (tester) async {
    await _capture(
      tester,
      'S-37-cast-none-found-dark',
      const _Scene(found: [], picker: CastPickerState(searchTimedOut: true)),
    );
    expect(_inSheet('Looking for Cast devices on your Wi-Fi…'), findsNothing);
  });

  testWidgets('asking for Nearby devices', (tester) async {
    await _capture(
      tester,
      'S-37-cast-asking-dark',
      const _Scene(picker: CastPickerState(pending: _display, asking: true)),
    );
  });

  testWidgets('refused', (tester) async {
    await _capture(
      tester,
      'S-37-cast-refused-dark',
      const _Scene(problem: CastAccessRefused(_display)),
    );
    expect(_inSheet('Open settings'), findsOneWidget);
  });

  testWidgets('lost connection', (tester) async {
    await _capture(
      tester,
      'S-37-cast-lost-light',
      const _Scene(problem: CastConnectionLost(_display)),
      dark: false,
    );
  });

  testWidgets('B-S40-CarMode while casting', (tester) async {
    debugDisableShadows = false;
    useScreen(tester, artboardPhone);
    final key = GlobalKey();
    final overrides = await _overrides(const _Scene(), next: _next);
    await tester.pumpWidget(
      nowPlayingHost(
        RepaintBoundary(
          key: key,
          child: const CarModePage(base: '/x/studio'),
        ),
        overrides: [
          ...overrides,
          nowPlayingCastTargetProvider.overrideWithValue(_speaker),
          screenAwakeProvider.overrideWithValue(FakeScreenAwake()),
        ],
        disableAnimations: true,
      ),
    );
    await _write(tester, key, 'B-S40-CarMode-casting-dark');
    expect(find.text('Car mode · On Living room'), findsOneWidget);
  });
}
