// Shared by the Now Playing tests (WI-036): the real OffbeatAudioHandler on
// the fake engine (no audio), WI-023's seeded library in memory (fictional
// tracks, for likes and the album / artist links), a fake palette per album
// in place of the accent engine, and a host for the screen's widgets at the
// artboards' 390 × 844 phone with its 54 px status bar.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/data/source/scan_providers.dart';
import 'package:offbeat_music/features/player/data/accent_providers.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/output_volume_providers.dart';
import 'package:offbeat_music/features/player/data/screen_awake_providers.dart';
import 'package:offbeat_music/features/player/data/spectrum_cache.dart';
import 'package:offbeat_music/features/player/data/spectrum_providers.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/data/waveform_cache.dart';
import 'package:offbeat_music/features/player/data/waveform_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/output_switcher.dart';
import 'package:offbeat_music/features/player/domain/output_volume.dart';
import 'package:offbeat_music/features/player/domain/screen_awake.dart';
import 'package:offbeat_music/features/player/domain/spectrum.dart';
import 'package:offbeat_music/features/player/domain/waveform.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../library/data/seeded_library.dart';
import '../../library/data/source/fake_music_source.dart';
import '../support/fake_audio_focus.dart';
import '../support/fake_playback_clock.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

/// The artboards' phone and status bar.
const Size artboardPhone = Size(390, 844);
const double artboardStatusBar = 54;

/// Track [n] of seeded album [album] as a queue item (as the app builds it).
MediaItem seedItem(int album, int n) =>
    OffbeatMediaItems.fromTrack(seedTrack(album, n));

/// The fake palette of an album: Brass's with its accents set to a colour
/// of the album's own (album 0 green-blue, 1 coral, others grey-blue), so a
/// test can tell which album's accent shows.
AccentPalette fakePaletteOf(String? album) {
  final index = album == null ? -1 : seedAlbums.indexOf(album);
  final accent = switch (index) {
    -1 => null,
    0 => const Color(0xFF7FD1C7),
    1 => const Color(0xFFF2A07B),
    _ => const Color(0xFFAEB8FF),
  };
  if (accent == null) return AccentPalette.fallback;
  return AccentPalette.fallback.copyWith(
    accentDark: accent,
    accentLight: Color.lerp(accent, const Color(0xFF000000), 0.5),
    glow: Color.lerp(accent, const Color(0xFF000000), 0.8),
  );
}

/// The fakes Now Playing runs on.
final class NowPlayingFakes {
  NowPlayingFakes._(this.db, this.engine, this.handler, this.clock);

  /// Opens the seeded library and a handler on the fake engine (unit
  /// tests).
  static Future<NowPlayingFakes> open() async =>
      NowPlayingFakes.on(await openSeededLibrary());

  /// A handler on the fake engine over [db]. Widget tests open [db] inside
  /// `tester.runAsync` (with `closeStreamsSynchronously`) but make the
  /// handler in the test's own zone, so its futures complete there.
  factory NowPlayingFakes.on(AppDatabase db) {
    final clock = FakePlaybackClock();
    final engine = FakePlaybackEngine()..now = () => clock.now;
    final handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
      timer: FakeTimers().start,
    );
    return NowPlayingFakes._(db, engine, handler, clock);
  }

  final AppDatabase db;

  /// Lyrics come from here (`lyricsText` by track id).
  final FakeMusicSource source = FakeMusicSource();

  /// The connected outputs; change them with [FakeOutputs.set].
  final FakeOutputs outputs = FakeOutputs();

  /// Makes waveforms (fictional levels); [FakeWaveforms.hold] keeps them
  /// waiting.
  final FakeWaveforms waveforms = FakeWaveforms();

  /// Makes the visualizer's spectra (WI-060); none is made until released.
  final FakeSpectra spectra = FakeSpectra();

  /// The phone's media volume (the Output sheet, WI-044).
  final FakeOutputVolume volume = FakeOutputVolume();
  final FakeOutputSwitcher switcher = FakeOutputSwitcher();
  final FakeScreenAwake screen = FakeScreenAwake();
  final FakePlaybackEngine engine;
  final OffbeatAudioHandler handler;
  final FakePlaybackClock clock;

  /// The albums whose palette was asked for, in order.
  final palettesAsked = <String?>[];

  List<Override> get overrides => [
    audioHandlerProvider.overrideWithValue(handler),
    appDatabaseProvider.overrideWithValue(db),
    musicSourceProvider.overrideWithValue(source),
    audioOutputsSourceProvider.overrideWithValue(outputs.stream),
    outputVolumeControlProvider.overrideWithValue(volume),
    outputSwitcherProvider.overrideWithValue(switcher),
    screenAwakeProvider.overrideWithValue(screen),
    ...waveforms.overrides,
    ...spectra.overrides,
    playbackClockProvider.overrideWithValue(clock.clock),
    accentPaletteProvider.overrideWith((ref) async {
      final album = ref.watch(currentTrackProvider.select((i) => i?.album));
      palettesAsked.add(album);
      return fakePaletteOf(album);
    }),
  ];

  /// Queues seeded tracks ([tracks] as (album, n)), from [start].
  Future<void> queue(List<(int, int)> tracks, {int start = 0}) =>
      handler.setQueue([
        for (final (album, n) in tracks) seedItem(album, n),
      ], startIndex: start);

  Future<void> close() async {
    await closeHandler();
    await db.close();
  }

  Future<void> closeHandler() async {
    if (!engine.disposed) await handler.dispose();
  }
}

/// [child] in the app's themes and localisation on the artboards' phone
/// (or [size]), with the status bar as padding, [textScale] and reduce
/// motion as asked, under a [ProviderScope] with [overrides].
Widget nowPlayingHost(
  Widget child, {
  required List<Override> overrides,
  bool dark = true,
  Size size = artboardPhone,
  double textScale = 1,
  bool disableAnimations = false,
}) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    theme: dark ? OffbeatTheme.dark : OffbeatTheme.light,
    debugShowCheckedModeBanner: false,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: size,
        padding: const EdgeInsets.only(top: artboardStatusBar),
        viewPadding: const EdgeInsets.only(top: artboardStatusBar),
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: app!,
    ),
    home: child,
  ),
);

/// Sets the test's screen to [size] logical pixels.
void useScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
}

/// The outputs the phone reports: [now], and every change made with [set].
final class FakeOutputs {
  List<AudioOutput> now = const [AudioOutput.speaker];
  final _changes = StreamController<List<AudioOutput>>.broadcast();

  Stream<List<AudioOutput>> stream() async* {
    yield now;
    yield* _changes.stream;
  }

  void set(List<AudioOutput> outputs) {
    now = outputs;
    _changes.add(outputs);
  }
}

/// The phone's media volume (WI-044): [now] of 15 steps at first; [set]
/// records each step asked and moves the volume there, as Android does;
/// [press] is the phone's own buttons.
final class FakeOutputVolume implements OutputVolumeControl {
  OutputVolume now = const OutputVolume(9, 15);
  final asked = <int>[];
  final _changes = StreamController<OutputVolume>.broadcast();

  @override
  Stream<OutputVolume> watch() async* {
    yield now;
    yield* _changes.stream;
  }

  @override
  Future<void> set(int step) async {
    asked.add(step);
    press(step);
  }

  void press(int step) {
    now = OutputVolume(step.clamp(0, now.maxStep), now.maxStep);
    _changes.add(now);
  }
}

/// Android's output switcher (WI-044 session 2): counts each [show] and
/// answers [path]; [fail] makes it throw as the plugin's `unavailable`.
final class FakeOutputSwitcher implements OutputSwitcher {
  int shown = 0;
  OutputSwitcherPath path = OutputSwitcherPath.mediaRouter;
  bool fail = false;

  @override
  Future<OutputSwitcherPath> show() async {
    shown++;
    if (fail) {
      throw PlatformException(code: 'unavailable');
    }
    return path;
  }
}

/// Keeping the screen on (WI-044, Car mode): [asked] records each call;
/// [on] is the screen's state now.
final class FakeScreenAwake implements ScreenAwake {
  final asked = <bool>[];
  bool get on => asked.lastOrNull ?? false;

  @override
  Future<void> keepOn(bool on) async => asked.add(on);
}

/// A [WaveformSource] with fictional levels (a ramp), counting what it is
/// asked; [hold] makes it wait; [fail] makes it throw. Its cache is a
/// folder in the system temp folder.
final class FakeWaveforms implements WaveformSource {
  final asked = <Uri>[];
  Completer<void>? hold;
  bool fail = false;
  Directory? _folder;

  @override
  Future<List<double>> levels(Uri track, {required int count}) async {
    asked.add(track);
    await hold?.future;
    if (fail) throw StateError('cannot decode');
    return [for (var i = 0; i < count; i++) (i % 40) / 80];
  }

  List<Override> get overrides => [
    waveformSourceProvider.overrideWithValue(this),
    waveformCacheProvider.overrideWith(
      (ref) async => WaveformCache(
        _folder ??= Directory.systemTemp.createTempSync('offbeat_waveforms'),
      ),
    ),
  ];
}

/// The visualizer's spectra (WI-060) in place of the Kotlin plugin and the
/// app-support folder: each track asked for waits until [release]d, then a
/// file of [frames] frames (every band at [level]) is written to a temp
/// folder.
final class FakeSpectra implements SpectrumSource {
  final asked = <Uri>[];
  int cancels = 0;
  int frames = 20;
  int level = 200;
  final Map<Uri, Completer<void>> _held = {};
  Directory? _folder;

  /// Lets [uri]'s spectrum be written.
  void release(Uri uri) => _held.remove(uri)?.complete();

  @override
  Future<int> make(Uri track, String path) async {
    asked.add(track);
    final gate = _held[track] = Completer<void>();
    await gate.future;
    final bytes = BytesBuilder()
      ..add([0x4F, 0x42, 0x53, 0x50, Spectrum.version, Spectrum.bands])
      ..add([Spectrum.framesPerSecond, 0])
      ..add([frames & 0xFF, frames >> 8 & 0xFF, 0, 0])
      ..add(List.filled(frames * Spectrum.bands, level));
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes.toBytes());
    return frames;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    for (final gate in _held.values) {
      gate.completeError(const SpectrumCancelled());
    }
    _held.clear();
  }

  List<Override> get overrides => [
    spectrumSourceProvider.overrideWithValue(this),
    spectrumCacheProvider.overrideWith(
      (ref) async => SpectrumCache(
        _folder ??= Directory.systemTemp.createTempSync('offbeat_spectra'),
      ),
    ),
  ];
}
