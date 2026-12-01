// WI-025 storage (schema v4): the last playback session and saved queues,
// on an in-memory database with fictional track ids. WI-055 (schema v5):
// the session keeps where its queue was started from.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/data/drift_playback_session_repository.dart';
import 'package:offbeat_music/features/player/data/drift_saved_queue_repository.dart';
import 'package:offbeat_music/features/player/domain/playback_session.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';

MediaId id(int n) => MediaId.mediaStore(n);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('playback session', () {
    late DriftPlaybackSessionRepository sessions;
    setUp(() => sessions = DriftPlaybackSessionRepository(db));

    final session = PlaybackSession(
      trackIds: [id(3), id(1), id(2)],
      playOrder: const [1, 2, 0],
      currentIndex: 2,
      position: const Duration(minutes: 1, seconds: 7, milliseconds: 250),
      shuffle: true,
      repeat: RepeatMode.all,
      source: const PlaylistPlaySource(7),
      savedAt: DateTime.utc(2026, 12, 1, 9, 30, 0, 125),
    );

    test('none at first; a saved session comes back as it was', () async {
      expect(await sessions.load(), isNull);
      await sessions.save(session);
      expect(await sessions.load(), session);
    });

    test('saving again replaces it (one row)', () async {
      await sessions.save(session);
      final next = PlaybackSession(
        trackIds: [id(9)],
        savedAt: DateTime.utc(2026, 12, 1, 10),
      );
      await sessions.save(next);
      expect(await sessions.load(), next);
      expect(await db.select(db.playbackSessions).get(), hasLength(1));
    });

    test('savePlace moves the current item and position only', () async {
      await sessions.savePlace(
        currentIndex: 1,
        position: const Duration(seconds: 3),
        savedAt: DateTime.utc(2026, 12, 1, 9),
      );
      expect(await sessions.load(), isNull, reason: 'nothing to update');

      await sessions.save(session);
      final at = DateTime.utc(2026, 12, 1, 9, 45);
      await sessions.savePlace(
        currentIndex: 0,
        position: const Duration(seconds: 12),
        savedAt: at,
      );
      expect(
        await sessions.load(),
        session.copyWith(
          currentIndex: 0,
          position: const Duration(seconds: 12),
          savedAt: at,
        ),
      );
    });

    test('every source comes back as it was saved (WI-055)', () async {
      for (final source in [
        AlbumPlaySource(id(104)),
        ArtistPlaySource(id(12)),
        const PlaylistPlaySource(0),
        PlaySource.liked,
        PlaySource.other,
      ]) {
        final saved = PlaybackSession(
          trackIds: [id(1)],
          source: source,
          savedAt: DateTime.utc(2026, 12, 1),
        );
        await sessions.save(saved);
        expect((await sessions.load())?.source, source);
      }
      final row = await db.select(db.playbackSessions).getSingle();
      expect((row.sourceKind, row.sourceId), (null, null), reason: 'other');
    });

    test('a source this version cannot read is other (WI-055)', () async {
      await sessions.save(session);
      await db.customStatement(
        "UPDATE playback_sessions SET source_kind = 'radio', source_id = 'x'",
      );
      final read = (await sessions.load())!;
      expect(read.source, PlaySource.other);
      expect(read.trackIds, session.trackIds, reason: 'the rest still read');
    });

    test('a session with nothing current and queue order', () async {
      final empty = PlaybackSession(
        trackIds: const [],
        savedAt: DateTime.utc(2026, 12, 1),
      );
      await sessions.save(empty);
      final read = (await sessions.load())!;
      expect(read.currentIndex, isNull);
      expect(read.playOrder, isNull);
      expect(read, empty);
    });

    test('clear forgets it; an unreadable row reads as none', () async {
      await sessions.save(session);
      await sessions.clear();
      expect(await sessions.load(), isNull);

      await db.customStatement(
        'INSERT INTO playback_sessions (id, track_ids_json, position_ms, '
        "shuffle, repeat, saved_at) VALUES (0, '[\"xx:1\"]', 0, 0, 'twice', "
        "'2026-12-01T08:00:00.000Z')",
      );
      expect(await sessions.load(), isNull);
    });
  });

  group('saved queues', () {
    late DriftSavedQueueRepository queues;
    var now = DateTime.utc(2026, 12, 1, 9);
    setUp(() {
      now = DateTime.utc(2026, 12, 1, 9);
      queues = DriftSavedQueueRepository(db, clock: () => now);
    });

    test('save keeps the tracks in order; listed newest first', () async {
      final morning = await queues.save('  Morning  ', [id(5), id(2), id(5)]);
      expect(morning.name, 'Morning');
      expect(morning.trackCount, 3);
      expect(await queues.trackIds(morning.id), [id(5), id(2), id(5)]);

      now = now.add(const Duration(hours: 1));
      final late = await queues.save('Late', [id(7)]);
      expect(await queues.watchAll().first, [late, morning]);
    });

    test('rename, delete (entries go with it), unknown ids', () async {
      final saved = await queues.save('Mix', [id(1), id(2)]);
      await queues.rename(saved.id, 'Road mix');
      expect((await queues.watchAll().first).single.name, 'Road mix');

      expect(() => queues.rename(999, 'x'), throwsArgumentError);
      expect(await queues.delete(saved.id), isTrue);
      expect(await queues.delete(saved.id), isFalse);
      expect(await queues.trackIds(saved.id), isEmpty);
      expect(await db.select(db.savedQueueEntries).get(), isEmpty);
    });

    test('a blank name or no tracks is refused', () async {
      expect(() => queues.save('  ', [id(1)]), throwsArgumentError);
      expect(() => queues.save('Empty', const []), throwsArgumentError);
      final saved = await queues.save('Ok', [id(1)]);
      expect(() => queues.rename(saved.id, ''), throwsArgumentError);
      expect(await queues.watchAll().first, hasLength(1));
    });

    test('the list updates when a queue is saved', () async {
      final lists = <int>[];
      final subscription = queues.watchAll().listen((l) => lists.add(l.length));
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      await queues.save('One', [id(1)]);
      await pumpEventQueue();
      expect(lists, [0, 1]);
    });
  });
}
