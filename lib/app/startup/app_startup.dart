import 'dart:async';
import 'dart:async' as dart_async show AsyncError;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart'
    show WidgetsBinding, basicLocaleListResolution;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../features/library/data/source/library_scanner.dart';
import '../../features/library/data/source/scan_providers.dart';
import '../../features/player/data/audio_providers.dart';
import '../../features/player/data/audio_startup.dart';
import '../../features/player/data/equalizer_providers.dart';
import '../../features/player/data/offbeat_audio_handler.dart';
import '../../features/player/data/playback_settings_providers.dart';
import '../../features/player/data/queue_providers.dart';
import '../../features/player/data/settings_interruption_preferences.dart';
import '../../features/settings/data/settings_providers.dart';
import '../../features/settings/data/shared_preferences_settings_repository.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/widgets/data/widget_providers.dart';
import '../../l10n/app_localizations.dart';

part 'app_startup.g.dart';

// Start-up (WI-026). `main.dart` shows S-01 Launch at once and starts the
// app here, off the first frame:
//
//   appServicesProvider  opens the database, loads the settings store and
//                        starts the audio service (the database in parallel
//                        with the other two; audio needs the settings);
//   appReadyProvider     then starts recording plays, restores the last
//                        session (paused) and marks the app ready; after
//                        that it starts startupRescanProvider in the
//                        background (only when access is already granted:
//                        start-up never asks).
//
// The feature providers that need a started service (database, settings,
// audio handler) are overridden with startedServiceOverrides, so they read
// what appServicesProvider opened; nothing may read them before it is done.

/// Failed start-up steps are not retried by Riverpod: S-01 shows the error
/// and the person retries.
Duration? _noRetry(int retryCount, Object error) => null;

/// The services start-up opens before anything else can run.
@immutable
final class AppServices {
  const AppServices({
    required this.database,
    required this.settings,
    required this.audioHandler,
  });

  final AppDatabase database;
  final SettingsRepository settings;
  final OffbeatAudioHandler audioHandler;
}

/// How each service is opened. [AppStartupSteps.device] opens the real ones;
/// tests pass fakes (an in-memory database, mock preferences, a handler on a
/// fake engine).
@immutable
final class AppStartupSteps {
  const AppStartupSteps({
    this.afterFirstFrame = _now,
    required this.openDatabase,
    required this.loadSettings,
    required this.startAudio,
  });

  /// The app's database on the device, opened and migrated, the settings
  /// store and the background audio service (WI-024).
  ///
  /// The settings store and the audio service are kept once they have
  /// started, so trying again after a failed start-up only repeats what
  /// failed (`AudioService.init` may run only once per process).
  factory AppStartupSteps.device() {
    final loadSettings = keepSuccess<void, SettingsRepository>(
      (_) => SharedPreferencesSettingsRepository.load(),
    );
    return AppStartupSteps(
      afterFirstFrame: () =>
          WidgetsBinding.instance.waitUntilFirstFrameRasterized,
      openDatabase: () async {
        final database = AppDatabase.openDefault();
        try {
          // drift opens (and migrates) on the first query.
          await database.customSelect('SELECT 1').get();
          return database;
        } catch (_) {
          await database.close();
          rethrow;
        }
      },
      loadSettings: () => loadSettings(null),
      startAudio: keepSuccess((SettingsRepository settings) {
        final strings = lookupAppLocalizations(
          basicLocaleListResolution(
            PlatformDispatcher.instance.locales,
            AppLocalizations.supportedLocales,
          ),
        );
        return startOffbeatAudio(
          preferences: SettingsInterruptionPreferences(settings),
          config: offbeatAudioServiceConfig(
            channelName: strings.playbackChannelName,
            channelDescription: strings.playbackChannelDescription,
          ),
        );
      }),
    );
  }

  /// Completes when the first frame (S-01) is on the screen; start-up
  /// waits for it, so its platform calls (path_provider, preferences,
  /// audio_service, all answered on Android's main thread) never compete
  /// with drawing S-01. On the API 37 emulator this measured the same as
  /// starting at once (WI-026 execution log); it keeps S-01 first on slower
  /// phones by construction.
  final Future<void> Function() afterFirstFrame;

  static Future<void> _now() async {}

  /// Opens the database and runs its migrations.
  final Future<AppDatabase> Function() openDatabase;

  /// Loads the settings store.
  final Future<SettingsRepository> Function() loadSettings;

  /// Starts the audio service with the user's interruption settings.
  final Future<OffbeatAudioHandler> Function(SettingsRepository settings)
  startAudio;

  /// [start], run once and kept once it succeeds: later calls get the
  /// same result whatever their argument. A failure is not kept, so the
  /// next call runs [start] again.
  @visibleForTesting
  static Future<T> Function(A) keepSuccess<A, T>(Future<T> Function(A) start) {
    Future<T>? kept;
    return (argument) =>
        kept ??= start(argument).catchError((Object error, StackTrace stack) {
          kept = null;
          Error.throwWithStackTrace(error, stack);
        });
  }
}

/// The start-up steps, timed from the start of `main` (the time to S-01 and
/// the time to ready, WI-026). Outside release builds each step is printed
/// as `Offbeat start-up: <step> <ms> ms`.
class StartupTimeline {
  StartupTimeline() : _watch = Stopwatch()..start();

  final Stopwatch _watch;
  final Map<String, Duration> _marks = {};

  /// Step names.
  static const firstFrame = 'first frame';
  static const database = 'database';
  static const settings = 'settings';
  static const audio = 'audio';
  static const ready = 'ready';
  static const rescan = 'rescan';

  /// When each step finished, in the order they finished.
  Map<String, Duration> get marks => Map.unmodifiable(_marks);

  /// Records that [step] finished now (the first time only).
  void mark(String step) {
    if (_marks.containsKey(step)) return;
    final at = _watch.elapsed;
    _marks[step] = at;
    if (!kReleaseMode) {
      debugPrint('Offbeat start-up: $step ${at.inMilliseconds} ms');
    }
  }
}

/// How start-up opens the services; tests override it.
@Riverpod(keepAlive: true)
AppStartupSteps appStartupSteps(Ref ref) => AppStartupSteps.device();

/// Start-up's timeline; `main.dart` overrides it with the one it started
/// first thing.
@Riverpod(keepAlive: true)
StartupTimeline startupTimeline(Ref ref) => StartupTimeline();

/// Opens the database, loads the settings store and starts the audio
/// service. The database is closed when the provider is disposed.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<AppServices> appServices(Ref ref) async {
  final steps = ref.watch(appStartupStepsProvider);
  final timeline = ref.watch(startupTimelineProvider);
  await steps.afterFirstFrame();

  final database = steps.openDatabase().then((db) {
    timeline.mark(StartupTimeline.database);
    return db;
  });
  final settingsAndAudio = () async {
    final settings = await steps.loadSettings();
    timeline.mark(StartupTimeline.settings);
    final handler = await steps.startAudio(settings);
    timeline.mark(StartupTimeline.audio);
    return (settings, handler);
  }();

  try {
    final (db, (settings, handler)) = await (database, settingsAndAudio).wait;
    ref.onDispose(() => unawaited(db.close()));
    return AppServices(database: db, settings: settings, audioHandler: handler);
  } on ParallelWaitError catch (e) {
    // Rethrow what failed (not the wrapper), and close a database that
    // opened while the other step failed.
    // (riverpod's AsyncError hides dart:async's, hence the prefix.)
    final (dart_async.AsyncError? dbError, dart_async.AsyncError? audioError) =
        e.errors;
    if (dbError == null) await (await database).close();
    final first = (dbError ?? audioError)!;
    Error.throwWithStackTrace(first.error, first.stackTrace);
  }
}

/// Hands what [appServicesProvider] opened to the feature providers. Used by
/// `main.dart` and by tests, with [appStartupStepsProvider] overridden.
final List<Override> startedServiceOverrides = [
  appDatabaseProvider.overrideWith(
    (ref) => ref.watch(appServicesProvider).requireValue.database,
  ),
  settingsRepositoryProvider.overrideWith(
    (ref) => ref.watch(appServicesProvider).requireValue.settings,
  ),
  audioHandlerProvider.overrideWith(
    (ref) => ref.watch(appServicesProvider).requireValue.audioHandler,
  ),
];

/// Done when the app can leave S-01: the services are open, plays are
/// recorded, the last session is restored (paused) and the home-screen
/// widgets follow playback (WI-050). Then starts the
/// background rescan ([startupRescanProvider]).
///
/// A session that cannot be restored is logged and skipped: the app still
/// starts (without keeping the session for this run).
@Riverpod(keepAlive: true, retry: _noRetry)
Future<void> appReady(Ref ref) async {
  await ref.watch(appServicesProvider.future);
  ref.watch(playHistoryRecordingProvider);
  // WI-041: the current output's equalizer settings play from now on.
  ref.watch(equalizerSyncProvider);
  // WI-042: speed, normalise volume and gapless play from now on.
  ref.watch(playbackSettingsSyncProvider);
  try {
    await ref.watch(playbackSessionProvider.future);
  } catch (error, stack) {
    debugPrint('Offbeat start-up: the last session was not restored: $error');
    debugPrintStack(stackTrace: stack, maxFrames: 8);
  }
  // WI-050: the home-screen widgets follow playback from now on, starting
  // with the restored session (paused) or "Nothing playing".
  ref.watch(homeWidgetSyncProvider);
  ref.read(startupTimelineProvider).mark(StartupTimeline.ready);
  ref.read(startupRescanProvider);
}

/// The rescan start-up runs after [appReadyProvider]: only when access to the
/// music library is already granted (start-up never asks; S-03 does). Null
/// when it did not run. Changed and new files are read, gone ones removed
/// (`LibraryScanner.scan`); screens watching the library update as it
/// writes.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<ScanResult?> startupRescan(Ref ref) async {
  final scanner = await ref.watch(libraryScannerProvider.future);
  final access = await scanner.checkAccess();
  if (!access.canRead) return null;
  ScanResult? result;
  try {
    await for (final event in scanner.scan()) {
      if (event is ScanFinished) result = event.result;
    }
  } catch (error) {
    debugPrint('Offbeat start-up: the library rescan failed: $error');
    rethrow;
  }
  ref.read(startupTimelineProvider).mark(StartupTimeline.rescan);
  return result;
}
