// Playlists CRUD (AC1) and entry order through insert, move and delete
// (AC2) on an in-memory database. Fictional names.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_smart_playlist_rule_repository.dart';
import 'package:offbeat_music/features/playlists/domain/playlist.dart';
import 'package:offbeat_music/features/playlists/domain/playlist_entry.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';

MediaId track(int id) => MediaId.mediaStore(id);

void main() {
  late AppDatabase db;
  late DriftPlaylistRepository repository;
  late DateTime now;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    // Local time with microseconds: stored as UTC, whole milliseconds.
    now = DateTime(2026, 11, 30, 21, 4, 9, 487, 123);
    repository = DriftPlaylistRepository(db, clock: () => now);
  });

  tearDown(() => db.close());

  // The clock's start as stored: the same instant in UTC, microseconds cut.
  DateTime storedLater(Duration by) =>
      DateTime(2026, 11, 30, 21, 4, 9, 487).add(by).toUtc();
  final stored = storedLater(Duration.zero);

  group('playlists (AC1)', () {
    test('create returns the stored playlist with a new id', () async {
      final made = await repository.create(
        name: 'Rain on the window',
        description: 'Slow songs for grey days',
        coverPath: '/covers/rain.jpg',
      );
      final second = await repository.create(name: 'Night drive');

      expect(made.id, isNot(second.id));
      expect(made.createdAt, stored);
      expect(made.createdAt.isUtc, isTrue);
      expect(made.updatedAt, stored);
      expect(await repository.byId(made.id), made);
      expect(await repository.byId(second.id), second);
      expect(second.description, isNull);
      expect(second.isSmart, isFalse);
      expect(await repository.all(), unorderedEquals([made, second]));
      expect(await repository.byId(999), isNull);
    });

    test('a smart playlist keeps its flag', () async {
      final smart = await repository.create(name: 'Fresh', isSmart: true);
      expect((await repository.byId(smart.id))!.isSmart, isTrue);
    });

    test('update saves every field and sets updatedAt only', () async {
      final made = await repository.create(
        name: 'Rain on the window',
        description: 'Slow songs',
        coverPath: '/covers/rain.jpg',
      );
      now = now.add(const Duration(minutes: 5));

      final updated = await repository.update(
        Playlist(
          id: made.id,
          name: 'Rain, again',
          isSmart: true,
          // Ignored: the repository owns the timestamps.
          createdAt: DateTime.utc(2000),
          updatedAt: DateTime.utc(2000),
        ),
      );

      final expected = Playlist(
        id: made.id,
        name: 'Rain, again',
        isSmart: true,
        createdAt: stored,
        updatedAt: storedLater(const Duration(minutes: 5)),
      );
      expect(updated, expected);
      expect(await repository.byId(made.id), expected);
    });

    test('update of a missing playlist returns null', () async {
      final ghost = Playlist(
        id: 42,
        name: 'Ghost',
        createdAt: stored,
        updatedAt: stored,
      );
      expect(await repository.update(ghost), isNull);
      expect(await repository.all(), isEmpty);
    });

    test('delete removes the playlist, its entries and its rule', () async {
      final made = await repository.create(name: 'Fresh', isSmart: true);
      final other = await repository.create(name: 'Keep');
      await repository.insert(made.id, [track(1), track(2)]);
      await repository.insert(other.id, [track(1)]);
      final rules = DriftSmartPlaylistRuleRepository(db);
      await rules.save(
        SmartPlaylistRule(playlistId: made.id, conditions: const []),
      );

      expect(await repository.delete(made.id), isTrue);

      expect(await repository.byId(made.id), isNull);
      expect(await repository.entries(made.id), isEmpty);
      expect(await rules.forPlaylist(made.id), isNull);
      expect(await repository.entries(other.id), hasLength(1));
      expect(await repository.delete(made.id), isFalse);
    });
  });

  group('entries (AC1, AC2)', () {
    late int playlistId;

    setUp(() async {
      playlistId = (await repository.create(name: 'Rain on the window')).id;
    });

    Future<List<int>> trackOrder() async => [
      for (final entry in await repository.entries(playlistId))
        int.parse(entry.trackId.sourceId),
    ];

    Future<void> expectGapFree() async {
      final positions = [
        for (final entry in await repository.entries(playlistId))
          entry.position,
      ];
      expect(positions, List.generate(positions.length, (i) => i));
    }

    test('insert appends by default and returns the new entries', () async {
      now = now.add(const Duration(minutes: 1));
      final added = await repository.insert(playlistId, [track(1), track(2)]);

      final addedAt = storedLater(const Duration(minutes: 1));
      expect(added, hasLength(2));
      expect(added[0].id, isNot(added[1].id));
      expect(
        added[1],
        PlaylistEntry(
          id: added[1].id,
          playlistId: playlistId,
          trackId: track(2),
          position: 1,
          addedAt: addedAt,
        ),
      );
      expect(await repository.entries(playlistId), added);
      expect((await repository.byId(playlistId))!.updatedAt, addedAt);

      await repository.insert(playlistId, [track(3)]);
      expect(await trackOrder(), [1, 2, 3]);
      await expectGapFree();
    });

    test('insert at a position shifts the later entries down', () async {
      await repository.insert(playlistId, [track(1), track(2), track(3)]);

      await repository.insert(playlistId, [track(8), track(9)], at: 1);
      expect(await trackOrder(), [1, 8, 9, 2, 3]);

      await repository.insert(playlistId, [track(7)], at: 0);
      expect(await trackOrder(), [7, 1, 8, 9, 2, 3]);

      await repository.insert(playlistId, [track(6)], at: 6);
      expect(await trackOrder(), [7, 1, 8, 9, 2, 3, 6]);
      await expectGapFree();
    });

    test('the same track can be added twice', () async {
      await repository.insert(playlistId, [track(1), track(1)]);
      final entries = await repository.entries(playlistId);
      expect(entries.map((e) => e.trackId), [track(1), track(1)]);
      expect(entries[0].id, isNot(entries[1].id));
    });

    test('insert checks the playlist and the position', () async {
      await repository.insert(playlistId, [track(1)]);

      expect(
        () => repository.insert(999, [track(1)]),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => repository.insert(playlistId, [track(2)], at: 2),
        throwsA(isA<RangeError>()),
      );
      expect(
        () => repository.insert(playlistId, [track(2)], at: -1),
        throwsA(isA<RangeError>()),
      );
      expect(await repository.insert(playlistId, const []), isEmpty);
      expect(await trackOrder(), [1]);
    });

    test('move down, up, to the ends and in place keeps the order', () async {
      final entries = await repository.insert(playlistId, [
        for (var i = 1; i <= 5; i++) track(i),
      ]);
      int entryOf(int trackNumber) => entries[trackNumber - 1].id;

      expect(await repository.move(entryOf(1), 3), isTrue);
      expect(await trackOrder(), [2, 3, 4, 1, 5]);

      expect(await repository.move(entryOf(5), 0), isTrue);
      expect(await trackOrder(), [5, 2, 3, 4, 1]);

      expect(await repository.move(entryOf(5), 4), isTrue);
      expect(await trackOrder(), [2, 3, 4, 1, 5]);

      expect(await repository.move(entryOf(4), 1), isTrue);
      expect(await trackOrder(), [2, 4, 3, 1, 5]);

      expect(await repository.move(entryOf(3), 2), isTrue);
      expect(await trackOrder(), [2, 4, 3, 1, 5]);
      await expectGapFree();

      // Entries keep their ids and added time through moves.
      final moved = await repository.entries(playlistId);
      expect(moved.map((e) => e.id).toSet(), entries.map((e) => e.id).toSet());
      expect(moved.map((e) => e.addedAt).toSet(), {entries.first.addedAt});
    });

    test('move sets updatedAt and checks its arguments', () async {
      final entries = await repository.insert(playlistId, [track(1), track(2)]);
      now = now.add(const Duration(hours: 1));

      await repository.move(entries[0].id, 1);
      expect(
        (await repository.byId(playlistId))!.updatedAt,
        storedLater(const Duration(hours: 1)),
      );
      expect(await repository.move(999, 0), isFalse);
      expect(
        () => repository.move(entries[0].id, 2),
        throwsA(isA<RangeError>()),
      );
      expect(
        () => repository.move(entries[0].id, -1),
        throwsA(isA<RangeError>()),
      );
      expect(await trackOrder(), [2, 1]);
    });

    test('remove closes the gap', () async {
      final entries = await repository.insert(playlistId, [
        for (var i = 1; i <= 5; i++) track(i),
      ]);

      expect(await repository.removeEntry(entries[1].id), isTrue);
      expect(await trackOrder(), [1, 3, 4, 5]);
      expect(await repository.removeEntry(entries[0].id), isTrue);
      expect(await trackOrder(), [3, 4, 5]);
      expect(await repository.removeEntry(entries[4].id), isTrue);
      expect(await trackOrder(), [3, 4]);
      await expectGapFree();

      expect(await repository.removeEntry(entries[4].id), isFalse);
    });

    test('a mixed sequence of changes keeps a gap-free order', () async {
      final ids = <int, int>{}; // track → entry id
      for (final entry in await repository.insert(playlistId, [
        for (var i = 1; i <= 6; i++) track(i),
      ])) {
        ids[int.parse(entry.trackId.sourceId)] = entry.id;
      }
      final expected = [1, 2, 3, 4, 5, 6];

      Future<void> check() async {
        expect(await trackOrder(), expected);
        await expectGapFree();
      }

      await repository.move(ids[6]!, 0);
      expected
        ..remove(6)
        ..insert(0, 6);
      await check();

      await repository.removeEntry(ids[3]!);
      expected.remove(3);
      await check();

      for (final entry in await repository.insert(playlistId, [
        track(7),
        track(8),
      ], at: 2)) {
        ids[int.parse(entry.trackId.sourceId)] = entry.id;
      }
      expected.insertAll(2, [7, 8]);
      await check();

      await repository.move(ids[1]!, 6);
      expected
        ..remove(1)
        ..insert(6, 1);
      await check();
    });

    test('changes to one playlist leave another alone', () async {
      final other = (await repository.create(name: 'Other')).id;
      await repository.insert(other, [track(10), track(11)]);
      final entries = await repository.insert(playlistId, [
        track(1),
        track(2),
        track(3),
      ]);

      await repository.move(entries[0].id, 2);
      await repository.removeEntry(entries[1].id);
      await repository.insert(playlistId, [track(4)], at: 0);

      expect(await trackOrder(), [4, 3, 1]);
      expect(
        [
          for (final e in await repository.entries(other))
            (e.trackId, e.position),
        ],
        [(track(10), 0), (track(11), 1)],
      );
    });
  });

  group('watched (WI-035)', () {
    test('watchById follows renames and deletion', () async {
      final made = await repository.create(name: 'Late shift');
      final seen = <String?>[];
      final done = repository
          .watchById(made.id)
          .map((p) => p?.name)
          .take(3)
          .forEach(seen.add);
      await pumpEventQueue();
      await repository.update(
        Playlist(
          id: made.id,
          name: 'Early shift',
          createdAt: made.createdAt,
          updatedAt: made.updatedAt,
        ),
      );
      await pumpEventQueue();
      await repository.delete(made.id);
      await done;
      expect(seen, ['Late shift', 'Early shift', null]);
    });

    test('watchEntries follows insert, move and remove, in order', () async {
      final made = await repository.create(name: 'Long drive');
      final seen = <List<int>>[];
      final done = repository
          .watchEntries(made.id)
          .map(
            (entries) => [
              for (final e in entries) int.parse(e.trackId.sourceId),
            ],
          )
          .take(4)
          .forEach(seen.add);
      await pumpEventQueue();
      final added = await repository.insert(made.id, [track(1), track(2)]);
      await pumpEventQueue();
      await repository.move(added.first.id, 1);
      await pumpEventQueue();
      await repository.removeEntry(added.last.id);
      await done;
      expect(seen, [
        <int>[],
        [1, 2],
        [2, 1],
        [1],
      ]);
    });
  });

  group('restore (WI-035: Undo after a delete)', () {
    test('puts the playlist back with its id, times and entries', () async {
      final made = await repository.create(
        name: 'Late shift',
        description: 'Night bus songs',
      );
      await repository.insert(made.id, [track(3), track(1), track(2)]);
      final entries = await repository.entries(made.id);
      await repository.delete(made.id);
      expect(await repository.byId(made.id), isNull);

      await repository.restore(made, entries);
      expect(await repository.byId(made.id), made);
      expect(await repository.entries(made.id), entries);
    });

    test('refuses when the id is taken', () async {
      final made = await repository.create(name: 'Late shift');
      await expectLater(
        repository.restore(made, const []),
        throwsA(isA<StateError>()),
      );
    });
  });
}
