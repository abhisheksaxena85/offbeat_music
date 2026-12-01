// WI-025 AC2: the last session is kept while the app runs and restored at
// launch, paused. "Kill and relaunch" is a database file that outlives one
// ProviderContainer, handler and engine, and is opened again by new ones
// (no flush on the way out, as a killed app gets none). Fictional tracks.
// The manual kill-and-relaunch check on a device moves to WI-026 (owner,
// 2026-12-01), where main.dart opens the database and reads
// playbackSessionProvider.
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/history/data/history_providers.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/data/playback_session_keeper.dart';
import 'package:offbeat_music/features/player/data/queue_providers.dart';
import 'package:offbeat_music/features/player/domain/playback_session.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';

import '../../library/domain/fixtures.dart';
import '../support/fake_audio_focus.dart';
import '../support/fake_playback_clock.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';

/// Fictional track n (n minutes long).
Track track(int n) => sampleTrack().copyWith(
  id: MediaId.mediaStore(n),
  uri: 'content://media/external/audio/media/$n',
  title: 'Song $n',
  duration: Duration(minutes: n + 2),
);

/// One run of the app: its database connection, engine, handler and
/// providers.
final class AppRun {
  AppRun(File file, FakePlaybackClock clock)
    : db = AppDatabase(NativeDatabase(file)),
      engine = FakePlaybackEngine() {
    engine.now = () => clock.now;
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        audioHandlerProvider.overrideWithValue(handler),
        playbackClockProvider.overrideWithValue(clock.clock),
        albumArtworkFinderProvider.overrideWithValue((_) async => null),
      ],
    );
  }

  final AppDatabase db;
  final FakePlaybackEngine engine;
  late final OffbeatAudioHandler handler;
  late final ProviderContainer container;

  /// What WI-026's start-up does: restore, then keep.
  Future<bool> start() => container.read(playbackSessionProvider.future);

  /// The app is killed: nothing is flushed or closed in order.
  Future<void> kill() async {
    container.dispose();
    await handler.dispose();
    await db.close();
  }

  List<String> queue() => [for (final i in handler.queue.value) i.id];
  PlaybackState get state => handler.playbackState.value;
}

/// Lets the keeper's writes reach the database file.
Future<void> settleWrites() => pumpEventQueue(times: 100);

void main() {
  late Directory folder;
  late File file;
  late FakePlaybackClock clock;
  final library = [for (var n = 1; n <= 5; n++) track(n)];

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('offbeat_session');
    file = File('${folder.path}/offbeat.sqlite');
    clock = FakePlaybackClock();
    final db = AppDatabase(NativeDatabase(file));
    final tracks = DriftTrackRepository(db);
    for (final t in library) {
      await tracks.save(t);
    }
    await db.close();
  });

  tearDown(() => folder.delete(recursive: true));

  group('kill and relaunch (AC2)', () {
    test('the same track and position, paused; queue, shuffle order and '
        'repeat as they were', () async {
      final first = AppRun(file, clock);
      expect(await first.start(), isFalse, reason: 'first launch');
      final controls = first.container.read(queueControlsProvider);
      await controls.playTracks(library, startIndex: 1);
      await first.handler.setRepeatMode(AudioServiceRepeatMode.all);
      await first.handler.setShuffleMode(AudioServiceShuffleMode.all);
      await first.handler.skipToNext();
      await first.handler.seek(const Duration(minutes: 1, seconds: 23));
      await first.handler.pause();
      await settleWrites();
      final queue = first.queue();
      final order = List.of(first.handler.playOrder);
      final current = first.handler.mediaItem.value!.id;
      await first.kill();

      final second = AppRun(file, clock);
      addTearDown(second.kill);
      expect(await second.start(), isTrue);

      expect(second.queue(), queue);
      expect(second.handler.mediaItem.value?.id, current);
      expect(
        second.state.updatePosition,
        const Duration(minutes: 1, seconds: 23),
      );
      expect(second.state.playing, isFalse, reason: 'restored paused');
      expect(second.handler.playOrder, order);
      expect(second.state.shuffleMode, AudioServiceShuffleMode.all);
      expect(second.state.repeatMode, AudioServiceRepeatMode.all);
      expect(second.engine.calls, isNot(contains('play')));
    });

    test('killed while playing: back to within 10 s of where it was', () async {
      final first = AppRun(file, clock);
      await first.start();
      await first.container.read(queueControlsProvider).playTracks(library);
      await settleWrites();

      clock.elapse(const Duration(seconds: 25));
      await settleWrites();
      await first.kill();

      final second = AppRun(file, clock);
      addTearDown(second.kill);
      expect(await second.start(), isTrue);
      expect(second.handler.mediaItem.value?.id, 'ms:1');
      expect(second.state.updatePosition, const Duration(seconds: 20));
      expect(second.state.playing, isFalse);
    });

    test('edits made before the kill are restored', () async {
      final first = AppRun(file, clock);
      await first.start();
      final controls = first.container.read(queueControlsProvider);
      await controls.playTracks([library[0], library[1]]);
      await controls.addToQueue([library[4]]);
      await controls.playNext([library[2]]);
      await controls.remove(2); // song 2
      await settleWrites();
      await first.kill();

      final second = AppRun(file, clock);
      addTearDown(second.kill);
      await second.start();
      expect(second.queue(), ['ms:1', 'ms:3', 'ms:5']);
    });

    test('the current track gone from the library: the next one, from its '
        'start', () async {
      final first = AppRun(file, clock);
      await first.start();
      await first.container
          .read(queueControlsProvider)
          .playTracks(library, startIndex: 2);
      await first.handler.seek(const Duration(seconds: 50));
      await first.handler.pause();
      await settleWrites();
      await first.kill();

      final db = AppDatabase(NativeDatabase(file));
      await DriftTrackRepository(db).delete(MediaId.mediaStore(3));
      await db.close();

      final second = AppRun(file, clock);
      addTearDown(second.kill);
      expect(await second.start(), isTrue);
      expect(second.queue(), ['ms:1', 'ms:2', 'ms:4', 'ms:5']);
      expect(second.handler.mediaItem.value?.id, 'ms:4');
      expect(second.state.updatePosition, Duration.zero);
    });

    test('an emptied queue restores nothing', () async {
      final first = AppRun(file, clock);
      await first.start();
      await first.container.read(queueControlsProvider).playTracks(library);
      await first.handler.setQueue(const []);
      await settleWrites();
      await first.kill();

      final second = AppRun(file, clock);
      addTearDown(second.kill);
      expect(await second.start(), isFalse);
      expect(second.queue(), isEmpty);
    });

    test('the queue keeps where it was started from (WI-055 AC3)', () async {
      const source = PlaylistPlaySource(3);
      final first = AppRun(file, clock);
      await first.start();
      await first.container
          .read(queueControlsProvider)
          .playTracks(library, startIndex: 1, source: source);
      await first.handler.setShuffleMode(AudioServiceShuffleMode.all);
      await first.handler.skipToNext();
      await first.handler.pause();
      await settleWrites();
      await first.kill();

      final second = AppRun(file, clock);
      expect(await second.start(), isTrue);
      expect(second.handler.queueSource, source);
      expect(second.queue(), [for (final t in library) t.id.value]);

      // Edits after the restore keep it; a new queue replaces it, and that
      // is what the next launch finds.
      final controls = second.container.read(queueControlsProvider);
      await controls.addToQueue([library[0]]);
      expect(second.handler.queueSource, source);
      final album = AlbumPlaySource(library[2].albumId);
      await controls.playTracks([library[2]], source: album);
      await settleWrites();
      await second.kill();

      final third = AppRun(file, clock);
      addTearDown(third.kill);
      expect(await third.start(), isTrue);
      expect(third.handler.queueSource, album);
      expect(third.queue(), [library[2].id.value]);
    });

    test('a play after the relaunch is recorded with the restored source '
        '(WI-055)', () async {
      final first = AppRun(file, clock);
      await first.start();
      await first.container
          .read(queueControlsProvider)
          .playTracks(library, source: PlaySource.liked);
      await first.handler.pause();
      await settleWrites();
      await first.kill();

      final second = AppRun(file, clock);
      addTearDown(second.kill);
      await second.start();
      second.container.read(playHistoryRecordingProvider);
      await second.handler.play();
      await settleWrites();
      second.engine.position += const Duration(seconds: 31);
      clock.elapse(const Duration(seconds: 31));
      await settleWrites();

      final plays = await second.container
          .read(playEventRepositoryProvider)
          .all();
      expect(
        [for (final p in plays) (p.trackId, p.source)],
        [(library[0].id, PlaySource.liked)],
      );
    });

    test('no track of the session left: nothing restored', () async {
      final first = AppRun(file, clock);
      await first.start();
      await first.container.read(queueControlsProvider).playTracks([
        library[0],
      ]);
      await settleWrites();
      await first.kill();

      final db = AppDatabase(NativeDatabase(file));
      await DriftTrackRepository(db).delete(MediaId.mediaStore(1));
      await db.close();

      final second = AppRun(file, clock);
      addTearDown(second.kill);
      expect(await second.start(), isFalse);
    });
  });

  test('savedQueuesProvider lists the saved queues, newest first', () async {
    final run = AppRun(file, clock);
    addTearDown(run.kill);
    final controls = run.container.read(queueControlsProvider);
    final lists = <List<String>>[];
    run.container.listen(
      savedQueuesProvider,
      (_, next) => lists.add([for (final q in next.value ?? []) q.name]),
      fireImmediately: true,
    );
    await controls.playTracks(library);
    await controls.saveQueue('Morning');
    await settleWrites();
    expect(lists.last, ['Morning']);
  });

  test(
    'playHistoryRecordingProvider records a play the play count sees',
    () async {
      final run = AppRun(file, clock);
      addTearDown(run.kill);
      run.container.read(playHistoryRecordingProvider);
      final counts = <int>[];
      run.container.listen(playCountProvider(MediaId.mediaStore(1)), (_, next) {
        if (next.hasValue) counts.add(next.value!);
      }, fireImmediately: true);
      await run.container.read(queueControlsProvider).playTracks(library);
      await settleWrites();
      clock.elapse(const Duration(seconds: 29));
      await settleWrites();
      clock.elapse(const Duration(seconds: 1));
      await settleWrites();
      expect(counts, [0, 1]);
    },
  );

  group('what the keeper writes', () {
    late FakePlaybackEngine engine;
    late OffbeatAudioHandler handler;
    late RecordingSessions sessions;
    late PlaybackSessionKeeper keeper;

    setUp(() {
      engine = FakePlaybackEngine()..now = () => clock.now;
      handler = OffbeatAudioHandler(
        engine,
        FakeSourceAvailability(),
        focus: FakeAudioFocus(),
        preferences: FakeInterruptionPreferences(),
      );
      sessions = RecordingSessions();
      keeper = PlaybackSessionKeeper(handler, sessions, clock: clock.clock)
        ..start();
    });

    tearDown(() async {
      await keeper.dispose();
      await handler.dispose();
    });

    MediaItem item(int n) => MediaItem(
      id: 'ms:$n',
      title: 'Song $n',
      duration: const Duration(minutes: 3),
      extras: const {'uri': 'content://media/external/audio/media/1'},
    );

    Future<void> settle() async {
      await pumpEventQueue();
      await keeper.flush();
    }

    test(
      'playing writes the position every 10 s, not the whole session',
      () async {
        await handler.setQueue([item(1), item(2)]);
        await handler.play();
        await settle();
        expect(sessions.calls, ['save'], reason: 'no clear at start');
        sessions.calls.clear();

        clock.elapse(const Duration(seconds: 35));
        await settle();
        expect(sessions.calls, ['place', 'place', 'place']);
        expect(sessions.lastPlace, (0, const Duration(seconds: 30)));
      },
    );

    test('a skip writes the place; a mode change writes the session', () async {
      await handler.setQueue([item(1), item(2), item(3)]);
      await settle();
      sessions.calls.clear();

      await handler.skipToNext();
      await settle();
      expect(sessions.calls, ['place']);
      expect(sessions.lastPlace?.$1, 1);

      await handler.setRepeatMode(AudioServiceRepeatMode.one);
      await settle();
      expect(sessions.calls.last, 'save');
      expect(sessions.saved?.repeat, RepeatMode.one);
      expect(sessions.saved?.currentIndex, 1);
    });

    test('a seek while paused writes the position once', () async {
      await handler.setQueue([item(1)]);
      await settle();
      sessions.calls.clear();
      await handler.seek(const Duration(seconds: 42));
      await settle();
      await handler.pause();
      await settle();
      expect(sessions.calls, ['place']);
      expect(sessions.lastPlace, (0, const Duration(seconds: 42)));
    });

    test(
      'an empty queue at start writes nothing; emptying it clears',
      () async {
        await settle();
        expect(sessions.calls, isEmpty);
        await handler.setQueue([item(1)]);
        await handler.setQueue(const []);
        await settle();
        expect(sessions.calls, ['save', 'clear']);
      },
    );

    test('the same tracks from another source: the session is written '
        '(WI-055)', () async {
      await handler.setQueue([item(1), item(2)]);
      await settle();
      sessions.calls.clear();

      await handler.setQueue([item(1), item(2)], source: PlaySource.liked);
      await settle();
      expect(sessions.calls, ['save']);
      expect(sessions.saved?.source, PlaySource.liked);

      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await handler.addToQueue([item(3)]);
      await settle();
      expect(sessions.saved?.source, PlaySource.liked, reason: 'kept');
    });

    test('a failed write is tried again with the next change', () async {
      sessions.failNext = true;
      await handler.setQueue([item(1), item(2)]);
      await settle();
      expect(sessions.saved, isNull);

      await handler.skipToNext();
      await settle();
      expect(sessions.saved?.currentIndex, 1, reason: 'whole session again');
    });
  });
}

/// A [PlaybackSessionRepository] that records what the keeper writes.
final class RecordingSessions implements PlaybackSessionRepository {
  final calls = <String>[];
  PlaybackSession? saved;
  (int?, Duration)? lastPlace;
  bool failNext = false;

  @override
  Future<PlaybackSession?> load() async => saved;

  @override
  Future<void> save(PlaybackSession session) async {
    calls.add('save');
    if (failNext) {
      failNext = false;
      throw StateError('disk full');
    }
    saved = session;
  }

  @override
  Future<void> savePlace({
    required int? currentIndex,
    required Duration position,
    required DateTime savedAt,
  }) async {
    calls.add('place');
    lastPlace = (currentIndex, position);
    saved = saved?.copyWith(currentIndex: currentIndex, position: position);
  }

  @override
  Future<void> clear() async {
    calls.add('clear');
    saved = null;
  }
}
