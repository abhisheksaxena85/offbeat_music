// Start-up on fakes (WI-026): an in-memory database, mock preferences, an
// audio handler on the fake engine, a fake music library and an artwork
// cache in a temporary folder. The same overrides main.dart uses
// (startedServiceOverrides) hand them to the feature providers, so tests
// run the real start-up wiring. Fictional data only.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:offbeat_music/app/startup/app_startup.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_controller.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/data/source/scan_providers.dart';
import 'package:offbeat_music/features/player/data/effects_providers.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';

import '../../features/library/data/source/fake_music_source.dart';
import '../../features/player/support/fake_audio_focus.dart';
import '../../features/player/support/fake_device_effects.dart';
import '../../features/player/support/fake_playback_engine.dart';
import '../../features/player/support/fake_source_availability.dart';
import '../../features/player/support/fake_timers.dart';
import '../../features/settings/support.dart';

/// One launch of the app on fakes.
final class FakeStartup {
  FakeStartup({
    this.storedSettings = const {},
    MusicAccess access = MusicAccess.denied,
    AppDatabase? database,
  }) : database =
           database ??
           AppDatabase(
             // Watched queries stop at once when the app stops listening
             // (WI-030: Home watches the library), so no drift timer is left
             // pending when a test ends on a screen change.
             DatabaseConnection(
               NativeDatabase.memory(),
               closeStreamsSynchronously: true,
             ),
           ),
       source = FakeMusicSource(access: access),
       engine = FakePlaybackEngine() {
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
      effects: effects,
    );
  }

  /// What the settings store holds when the app starts (`settings.<name>`).
  final Map<String, Object> storedSettings;

  final AppDatabase database;
  final FakeMusicSource source;
  final FakePlaybackEngine engine;
  late final OffbeatAudioHandler handler;

  /// The player's Bass boost and Wider stereo (WI-058): the phone has both.
  final FakeDeviceEffects effects = FakeDeviceEffects();

  /// The phone's Mono audio (WI-058): off.
  final FakeSystemMono mono = FakeSystemMono();

  /// The timer Home's greeting waits for its next change on (WI-030): it
  /// fires only when a test moves it, so no real timer outlives a test.
  final FakeTimers homeTimers = FakeTimers();

  /// Home's local time when the test starts, moved on by [homeTimers];
  /// null: the real time.
  DateTime? homeStart;
  final timeline = StartupTimeline();

  /// Steps that fail until [failures] runs out: `database`, `settings` or
  /// `audio`, each once per entry.
  final List<String> failures = [];

  /// Completes each step only when the test says so (null: at once).
  Completer<void>? gate;

  /// How many times each step ran.
  final Map<String, int> runs = {};

  Directory? _artworkFolder;

  Future<void> _step(String name) async {
    runs[name] = (runs[name] ?? 0) + 1;
    await gate?.future;
    if (failures.remove(name)) {
      throw StateError('fake $name step failed');
    }
  }

  AppStartupSteps get steps => AppStartupSteps(
    openDatabase: () async {
      await _step(StartupTimeline.database);
      return database;
    },
    loadSettings: () async {
      await _step(StartupTimeline.settings);
      final SettingsRepository store = await freshStore(storedSettings);
      return store;
    },
    startAudio: (settings) async {
      await _step(StartupTimeline.audio);
      return handler;
    },
  );

  /// Everything a `ProviderScope` / `ProviderContainer` needs to run the
  /// app's start-up on these fakes.
  List<Override> get overrides => [
    appStartupStepsProvider.overrideWithValue(steps),
    startupTimelineProvider.overrideWithValue(timeline),
    ...startedServiceOverrides,
    musicSourceProvider.overrideWithValue(source),
    systemMonoProvider.overrideWithValue(mono),
    artworkCacheProvider.overrideWith((ref) async {
      final folder = _artworkFolder ??= Directory.systemTemp.createTempSync(
        'offbeat_artwork',
      );
      return ArtworkCache(folder);
    }),
    albumArtworkFinderProvider.overrideWithValue((_) async => null),
    homeClockProvider.overrideWithValue(
      HomeClock(
        now: () => homeStart?.add(homeTimers.now) ?? DateTime.now(),
        timer: homeTimers.start,
      ),
    ),
  ];

  /// Releases the fakes. `appServicesProvider` closes the database when its
  /// container is disposed without waiting; closing it here too makes sure
  /// it is closed before the next test opens another.
  Future<void> dispose() async {
    await handler.dispose();
    await database.close();
    final folder = _artworkFolder;
    if (folder != null && folder.existsSync()) {
      folder.deleteSync(recursive: true);
    }
  }
}
