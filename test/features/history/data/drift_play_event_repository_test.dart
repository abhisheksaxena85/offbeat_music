// Play history CRUD (AC1) on an in-memory database.
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/history/data/drift_play_event_repository.dart';
import 'package:offbeat_music/features/history/domain/play_event.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

void main() {
  late AppDatabase db;
  late DriftPlayEventRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftPlayEventRepository(db);
  });

  tearDown(() => db.close());

  final morning = DateTime.utc(2026, 11, 30, 8, 15, 0, 250);
  final evening = DateTime.utc(2026, 11, 30, 21, 4, 9, 487);

  test('record returns the stored play with a new id', () async {
    final first = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: const Duration(minutes: 3, seconds: 42),
    );
    final second = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: evening,
      listened: const Duration(seconds: 30),
    );

    expect(first.id, isNot(second.id));
    expect(await repository.byId(first.id), first);
    expect(await repository.byId(second.id), second);
    expect(await repository.byId(999), isNull);
    expect(await repository.all(), [second, first]);
  });

  test('time and duration keep whole milliseconds, in UTC', () async {
    final played = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: DateTime(2026, 11, 30, 21, 4, 9, 487, 999),
      listened: const Duration(seconds: 31, microseconds: 1500),
    );

    final read = await repository.byId(played.id);
    expect(read, played);
    expect(read!.playedAt, DateTime(2026, 11, 30, 21, 4, 9, 487).toUtc());
    expect(read.playedAt.isUtc, isTrue);
    expect(read.listened, const Duration(seconds: 31, milliseconds: 1));
  });

  test('update saves every field of an existing play', () async {
    final played = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: const Duration(seconds: 30),
    );
    final updated = PlayEvent(
      id: played.id,
      trackId: MediaId.mediaStore(102),
      playedAt: evening,
      listened: const Duration(minutes: 2),
    );

    expect(await repository.update(updated), isTrue);
    expect(await repository.byId(played.id), updated);

    final missing = PlayEvent(
      id: 999,
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: Duration.zero,
    );
    expect(await repository.update(missing), isFalse);
    expect(await repository.all(), [updated]);
  });

  test('delete removes the play and reports whether it existed', () async {
    final played = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: const Duration(seconds: 30),
    );

    expect(await repository.delete(played.id), isTrue);
    expect(await repository.byId(played.id), isNull);
    expect(await repository.delete(played.id), isFalse);
  });

  test('clear removes every play and says how many there were '
      '(WI-045)', () async {
    for (final at in [morning, evening]) {
      await repository.record(
        trackId: MediaId.mediaStore(101),
        playedAt: at,
        listened: const Duration(seconds: 30),
      );
    }

    expect(await repository.clear(), 2);
    expect(await repository.all(), isEmpty);
    expect(await repository.clear(), 0);
  });

  group('where the play started (WI-055)', () {
    test('a play is recorded with its source and read back with it', () async {
      final sources = [
        AlbumPlaySource(MediaId.mediaStore(104)),
        ArtistPlaySource(MediaId.mediaStore(12)),
        const PlaylistPlaySource(3),
        PlaySource.liked,
        PlaySource.other,
      ];
      final played = [
        for (final source in sources)
          await repository.record(
            trackId: MediaId.mediaStore(101),
            playedAt: morning,
            listened: const Duration(seconds: 30),
            source: source,
          ),
      ];
      expect([for (final p in played) p.source], sources);
      expect([
        for (final p in played) (await repository.byId(p.id))!.source,
      ], sources);

      final rows = await (db.select(
        db.playEvents,
      )..orderBy([(e) => OrderingTerm.asc(e.id)])).get();
      expect(
        [for (final r in rows) (r.sourceKind, r.sourceId)],
        [
          ('album', 'ms:104'),
          ('artist', 'ms:12'),
          ('playlist', '3'),
          ('liked', null),
          (null, null),
        ],
      );
    });

    test('no source given: other; update keeps or changes it', () async {
      final played = await repository.record(
        trackId: MediaId.mediaStore(101),
        playedAt: morning,
        listened: const Duration(seconds: 30),
      );
      expect(played.source, PlaySource.other);

      final sourced = await repository.record(
        trackId: MediaId.mediaStore(102),
        playedAt: evening,
        listened: const Duration(seconds: 30),
        source: const PlaylistPlaySource(3),
      );
      final longer = PlayEvent(
        id: sourced.id,
        trackId: sourced.trackId,
        playedAt: sourced.playedAt,
        listened: const Duration(minutes: 2),
        source: sourced.source,
      );
      expect(await repository.update(longer), isTrue);
      expect(await repository.byId(sourced.id), longer);
    });

    test('a row with no source (recorded before v5) or one this version '
        'cannot read is other', () async {
      await db.customStatement(
        'INSERT INTO play_events (id, track_id, played_at, listened_ms, '
        "source_kind, source_id) VALUES (1, 'ms:101', "
        "'2026-11-30T08:00:00.000Z', 30000, NULL, NULL), (2, 'ms:101', "
        "'2026-11-30T09:00:00.000Z', 30000, 'radio', 'x'), (3, 'ms:101', "
        "'2026-11-30T10:00:00.000Z', 30000, 'playlist', 'not a number')",
      );
      expect(
        [for (final p in await repository.all()) (p.id, p.source)],
        [(3, PlaySource.other), (2, PlaySource.other), (1, PlaySource.other)],
      );
    });
  });

  test('watchLastPlayed gives the newest play of the track, in UTC, and '
      'null when it has none (WI-046, S-54)', () async {
    final track = MediaId.mediaStore(101);
    final other = MediaId.mediaStore(102);
    expect(await repository.watchLastPlayed(track).first, isNull);

    await repository.record(
      trackId: track,
      playedAt: evening,
      listened: const Duration(seconds: 40),
    );
    await repository.record(
      trackId: track,
      playedAt: morning,
      listened: const Duration(seconds: 40),
    );
    await repository.record(
      trackId: other,
      playedAt: evening.add(const Duration(hours: 1)),
      listened: const Duration(seconds: 40),
    );

    final last = await repository.watchLastPlayed(track).first;
    expect(last, evening);
    expect(last!.isUtc, isTrue);

    await repository.clear();
    expect(await repository.watchLastPlayed(track).first, isNull);
  });
}
