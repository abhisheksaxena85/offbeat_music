// WI-026 session 1: the start-up wiring on fakes. The database, the settings
// store and the audio handler reach the feature providers through the same
// overrides main.dart uses; the last session comes back paused; plays are
// recorded; a rescan runs only when access is already granted, and nothing
// asks for access. Fictional tracks only.
import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/startup/app_startup.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/drift_playback_session_repository.dart';
import 'package:offbeat_music/features/player/data/queue_providers.dart';
import 'package:offbeat_music/features/player/domain/playback_session.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../features/library/domain/fixtures.dart';
import 'fake_startup.dart';

/// Fictional track n.
Track track(int n) => sampleTrack().copyWith(
  id: MediaId.mediaStore(n),
  uri: 'content://media/external/audio/media/$n',
  title: 'Song $n',
  duration: Duration(minutes: n + 2),
);

void main() {
  late FakeStartup app;
  late ProviderContainer container;

  void launch(FakeStartup startup) {
    app = startup;
    container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.dispose();
    });
  }

  group('services', () {
    test('the feature providers get the started database, settings store '
        'and audio handler', () async {
      launch(FakeStartup());
      final services = await container.read(appServicesProvider.future);

      expect(container.read(appDatabaseProvider), same(app.database));
      expect(container.read(appDatabaseProvider), same(services.database));
      expect(
        container.read(settingsRepositoryProvider),
        same(services.settings),
      );
      expect(container.read(audioHandlerProvider), same(app.handler));
    });

    test('nothing can read a started service before start-up is done', () {
      launch(FakeStartup()..gate = Completer<void>());
      container.read(appServicesProvider);

      expect(() => container.read(appDatabaseProvider), throwsA(anything));
      expect(
        () => container.read(settingsRepositoryProvider),
        throwsA(anything),
      );
      expect(() => container.read(audioHandlerProvider), throwsA(anything));
    });

    test('the database opens while the settings store loads; audio starts '
        'after the settings (it needs them)', () async {
      final gate = Completer<void>();
      launch(FakeStartup()..gate = gate);
      final services = container.read(appServicesProvider.future);
      await pumpEventQueue();

      expect(app.runs, {
        StartupTimeline.database: 1,
        StartupTimeline.settings: 1,
      }, reason: 'both started before either finished');

      gate.complete();
      await services;
      expect(app.runs[StartupTimeline.audio], 1);
      expect(
        app.timeline.marks.keys,
        containsAll([
          StartupTimeline.database,
          StartupTimeline.settings,
          StartupTimeline.audio,
        ]),
      );
    });

    test('the stored settings are what the providers hold', () async {
      launch(
        FakeStartup(
          storedSettings: {
            'settings.themeMode': 'light',
            'settings.appMode': 'studio',
            'settings.firstRunComplete': true,
          },
        ),
      );
      await container.read(appReadyProvider.future);

      expect(container.read(themeModeSettingProvider), ThemeMode.light);
      expect(container.read(appModeSettingProvider), AppMode.studio);
      expect(container.read(firstRunCompleteSettingProvider), isTrue);
    });

    test('a failed step fails start-up; trying again runs it again and '
        'starts', () async {
      launch(FakeStartup()..failures.add(StartupTimeline.database));

      await expectLater(
        container.read(appReadyProvider.future),
        throwsA(isA<StateError>()),
      );
      expect(container.read(appServicesProvider).hasError, isTrue);

      container.invalidate(appServicesProvider);
      await container.read(appReadyProvider.future);
      expect(app.runs[StartupTimeline.database], 2);
      expect(container.read(appDatabaseProvider), same(app.database));
    });

    test('a failed audio start fails start-up too', () async {
      launch(FakeStartup()..failures.add(StartupTimeline.audio));
      await expectLater(
        container.read(appServicesProvider.future),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('keepSuccess (device steps)', () {
    test('a step that succeeded is not run again', () async {
      var runs = 0;
      final step = AppStartupSteps.keepSuccess<int, String>((n) async {
        runs++;
        return 'run $runs with $n';
      });

      expect(await step(1), 'run 1 with 1');
      expect(await step(2), 'run 1 with 1');
      expect(runs, 1);
    });

    test('a step that failed runs again', () async {
      var runs = 0;
      final step = AppStartupSteps.keepSuccess<void, int>((_) async {
        runs++;
        if (runs == 1) throw StateError('first try fails');
        return runs;
      });

      await expectLater(step(null), throwsA(isA<StateError>()));
      expect(await step(null), 2);
      expect(await step(null), 2);
    });
  });

  group('ready', () {
    test('a first launch is ready with nothing to restore', () async {
      launch(FakeStartup());
      await container.read(appReadyProvider.future);

      expect(await container.read(playbackSessionProvider.future), isFalse);
      expect(app.handler.queue.value, isEmpty);
      expect(app.timeline.marks, contains(StartupTimeline.ready));
    });

    test('the last session is restored, paused, at its place', () async {
      final startup = FakeStartup();
      final tracks = DriftTrackRepository(startup.database);
      for (var n = 1; n <= 3; n++) {
        await tracks.save(track(n));
      }
      await DriftPlaybackSessionRepository(startup.database).save(
        PlaybackSession(
          trackIds: [for (var n = 1; n <= 3; n++) MediaId.mediaStore(n)],
          currentIndex: 1,
          position: const Duration(minutes: 1, seconds: 20),
          repeat: RepeatMode.all,
          savedAt: DateTime.utc(2026, 12, 1),
        ),
      );
      launch(startup);

      await container.read(appReadyProvider.future);

      final handler = app.handler;
      expect(
        [for (final item in handler.queue.value) item.id],
        [for (var n = 1; n <= 3; n++) MediaId.mediaStore(n).value],
      );
      expect(handler.mediaItem.value?.id, MediaId.mediaStore(2).value);
      expect(
        handler.playbackState.value.updatePosition,
        const Duration(minutes: 1, seconds: 20),
      );
      expect(handler.playbackState.value.playing, isFalse);
      expect(app.engine.calls, isNot(contains('play')));
    });

    test('plays are recorded from start-up on', () async {
      launch(FakeStartup());
      await container.read(appReadyProvider.future);

      expect(container.read(playHistoryRecordingProvider.exists), isTrue);
      expect(container.read(playbackSessionProvider.exists), isTrue);
    });

    test('a session that cannot be restored does not stop the app', () async {
      launch(FakeStartup());
      container.dispose();
      container = ProviderContainer(
        overrides: [
          ...app.overrides,
          playbackSessionRepositoryProvider.overrideWith(
            (ref) => throw StateError('session store unreadable'),
          ),
        ],
      );

      await container.read(appReadyProvider.future);
      expect(app.timeline.marks, contains(StartupTimeline.ready));
    });
  });

  group('rescan', () {
    test('runs after ready when access is already granted', () async {
      launch(FakeStartup(access: MusicAccess.granted));
      app.source
        ..put(track(1))
        ..put(track(2));

      await container.read(appReadyProvider.future);
      final result = await container.read(startupRescanProvider.future);

      expect(result, isNotNull);
      expect(result!.added, 2);
      expect(
        await DriftTrackRepository(app.database).byId(track(2).id),
        isNotNull,
      );
      expect(app.source.requestCount, 0, reason: 'start-up never asks');
      expect(app.timeline.marks, contains(StartupTimeline.rescan));
    });

    for (final access in [MusicAccess.denied, MusicAccess.revoked]) {
      test(
        'does not run, and does not ask, when access is ${access.name}',
        () async {
          launch(FakeStartup(access: access)..source.put(track(1)));

          await container.read(appReadyProvider.future);
          expect(await container.read(startupRescanProvider.future), isNull);
          expect(app.source.baselines, isEmpty, reason: 'no scan');
          expect(app.source.requestCount, 0);
        },
      );
    }
  });
}
