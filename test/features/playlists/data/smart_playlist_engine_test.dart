// The smart playlist rules engine (WI-047, AC1): every rule type and every
// combination against the seeded library (240 fictional tracks with
// genres, years, plays, dates added and likes), checked against a plain
// Dart reading of the same facts; then sort, limit, the live stream, tag
// edits and Clear history.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/history/data/drift_play_event_repository.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/data/smart_playlist_engine.dart';
import 'package:offbeat_music/features/playlists/domain/like.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';

import '../../library/data/seeded_library.dart';

/// "Now" for the tests: 30 days after the first album was added (album k
/// is added k days after it), so albums 20 and later were added within the
/// last 10 days (album 20's first track exactly 10 days ago).
final DateTime now = seedStart.add(const Duration(days: 30));

/// The year a tag edit gives track 0/1 (the file says 2010).
const int editedYear = 1999;

/// One condition of each kind and each variant.
const List<SmartCondition> everyCondition = [
  GenreCondition('Indie'),
  GenreCondition('Folk', exclude: true),
  YearCondition(from: 2010, to: 2014),
  YearCondition(from: editedYear, to: editedYear),
  PlayCountCondition(CountComparison.fewerThan, 3),
  PlayCountCondition(CountComparison.moreThan, 0),
  AddedWithinCondition(10, PeriodUnit.days),
  AddedWithinCondition(2, PeriodUnit.weeks),
  AddedWithinCondition(1, PeriodUnit.months),
  LikedCondition(),
  LikedCondition(liked: false),
];

/// What the rules read about a seeded track, from the seed's own lists.
final class Facts {
  Facts(Track track)
    : genre = track.genre,
      year = track.id == seedTrackId(0, 1) ? editedYear : track.year,
      plays = seedPlays
          .where((p) => seedTrackId(p.$1, p.$2) == track.id)
          .fold(0, (sum, p) => sum + p.$3),
      added = track.dateAdded,
      liked = seedLikes.contains(track.id.value);

  final String? genre;
  final int? year;
  final int plays;
  final DateTime added;
  final bool liked;

  bool matches(SmartCondition condition) => switch (condition) {
    GenreCondition(:final genre, exclude: false) => this.genre == genre,
    GenreCondition(:final genre, exclude: true) => this.genre != genre,
    YearCondition(:final from, :final to) =>
      year != null && year! >= from && year! <= to,
    PlayCountCondition(comparison: CountComparison.fewerThan, :final count) =>
      plays < count,
    PlayCountCondition(comparison: CountComparison.moreThan, :final count) =>
      plays > count,
    AddedWithinCondition(:final amount, :final unit) => !added.isBefore(
      addedSince(now, amount, unit),
    ),
    LikedCondition(:final liked) => this.liked == liked,
  };

  bool matchesAll(SmartMatch match, List<SmartCondition> conditions) =>
      conditions.isEmpty ||
      switch (match) {
        SmartMatch.all => conditions.every(matches),
        SmartMatch.any => conditions.any(matches),
      };
}

/// Every subset of [items] with at most [size] items, in order.
List<List<T>> subsets<T>(List<T> items, int size) {
  final out = <List<T>>[];
  void walk(int from, List<T> chosen) {
    if (chosen.isNotEmpty) out.add([...chosen]);
    if (chosen.length == size) return;
    for (var i = from; i < items.length; i++) {
      walk(i + 1, [...chosen, items[i]]);
    }
  }

  walk(0, []);
  return out;
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = await openSeededLibrary();
    await DriftTrackRepository(db).saveOverride(
      TagOverride(
        trackId: seedTrackId(0, 1),
        year: editedYear,
        updatedAt: seedPlaysStart,
      ),
    );
  });

  tearDown(() => db.close());

  /// The ids the engine matches (no limit; title order).
  Future<Set<MediaId>> matched(
    List<SmartCondition> conditions, {
    SmartMatch match = SmartMatch.all,
  }) async {
    final result = await watchSmartPlaylist(
      db,
      match: match,
      conditions: conditions,
      sort: SmartSort.title,
      clock: () => now,
    ).first;
    expect(result.matched, result.tracks.length);
    return {for (final track in result.tracks) track.id};
  }

  Set<MediaId> expected(
    List<SmartCondition> conditions, {
    SmartMatch match = SmartMatch.all,
  }) => {
    for (final track in seedTracks)
      if (Facts(track).matchesAll(match, conditions)) track.id,
  };

  Set<MediaId> ids(Iterable<(int, int)> tracks) => {
    for (final (album, n) in tracks) seedTrackId(album, n),
  };

  Set<MediaId> albums(Iterable<int> albums) => {
    for (final album in albums)
      for (var n = 0; n < 10; n++) seedTrackId(album, n),
  };

  group('each rule type', () {
    test('no conditions: every song in the library', () async {
      expect(await matched(const []), hasLength(240));
      expect(await matched(const [], match: SmartMatch.any), hasLength(240));
    });

    test('Genre is: exact genre, songs without a genre never', () async {
      expect(
        await matched(const [GenreCondition('Indie')]),
        albums([0, 4, 8, 12, 16, 20]),
      );
      expect(await matched(const [GenreCondition('Nope')]), isEmpty);
    });

    test(
      'Genre is not: every other song, also those without a genre',
      () async {
        final notFolk = await matched(const [
          GenreCondition('Folk', exclude: true),
        ]);
        expect(notFolk, hasLength(190)); // Folk: albums 3, 11, 15, 19, 23.
        expect(notFolk, containsAll(albums([7]))); // No genre tag.
        expect(notFolk.intersection(albums([3, 11, 15, 19, 23])), isEmpty);
      },
    );

    test(
      'Year between: both ends included, with the tag edit, no year never',
      () async {
        // Albums 0–2 are 2010–2012; track 0/1 is edited to 1999.
        expect(
          await matched(const [YearCondition(from: 2010, to: 2012)]),
          albums([0, 1, 2]).difference(ids([(0, 1)])),
        );
        expect(
          await matched(const [
            YearCondition(from: editedYear, to: editedYear),
          ]),
          ids([(0, 1)]),
        );
        // Album 5 has no year: in no range.
        final wide = await matched(const [YearCondition(from: 0, to: 9999)]);
        expect(wide, hasLength(230));
        expect(wide.intersection(albums([5])), isEmpty);
      },
    );

    test('Plays fewer than / more than: recorded plays, strictly', () async {
      // Played: 0/0 ×5, 0/1 ×3, 6/4 ×4, 6/5 ×1, 12/9 ×2, 3/2 ×1, 20/0 ×3.
      expect(
        await matched(const [PlayCountCondition(CountComparison.moreThan, 2)]),
        ids([(0, 0), (0, 1), (6, 4), (20, 0)]),
      );
      expect(
        await matched(const [PlayCountCondition(CountComparison.moreThan, 0)]),
        hasLength(7),
      );
      expect(
        await matched(const [PlayCountCondition(CountComparison.fewerThan, 1)]),
        hasLength(233),
      );
      expect(
        await matched(const [PlayCountCondition(CountComparison.fewerThan, 3)]),
        hasLength(240 - 4),
      );
    });

    test(
      'Added within days / weeks / months: from now, the limit included',
      () async {
        // Album 20's first track was added exactly 10 days before now.
        expect(
          await matched(const [AddedWithinCondition(10, PeriodUnit.days)]),
          albums([20, 21, 22, 23]),
        );
        expect(
          await matched(const [AddedWithinCondition(2, PeriodUnit.weeks)]),
          albums([for (var a = 16; a < 24; a++) a]),
        );
        expect(
          await matched(const [AddedWithinCondition(1, PeriodUnit.months)]),
          hasLength(240),
        );
        expect(
          await matched(const [AddedWithinCondition(1, PeriodUnit.days)]),
          isEmpty, // The newest album came 7 days before now.
        );
      },
    );

    test('Liked / not liked: likes of songs in the library', () async {
      final liked = ids([(0, 0), (4, 4), (9, 1), (23, 9)]);
      expect(await matched(const [LikedCondition()]), liked);
      final notLiked = await matched(const [LikedCondition(liked: false)]);
      expect(notLiked, hasLength(236));
      expect(notLiked.intersection(liked), isEmpty);
    });
  });

  group('combinations', () {
    test('All: every condition must hold', () async {
      expect(
        await matched(const [
          GenreCondition('Indie'),
          PlayCountCondition(CountComparison.moreThan, 0),
        ]),
        ids([(0, 0), (0, 1), (12, 9), (20, 0)]),
      );
    });

    test('Any: one condition is enough', () async {
      expect(
        await matched(const [
          LikedCondition(),
          PlayCountCondition(CountComparison.moreThan, 2),
        ], match: SmartMatch.any),
        ids([(0, 0), (0, 1), (4, 4), (6, 4), (9, 1), (20, 0), (23, 9)]),
      );
    });

    test('the same type twice: All narrows, Any widens', () async {
      const indieOrJazz = [GenreCondition('Indie'), GenreCondition('Jazz')];
      expect(await matched(indieOrJazz), isEmpty);
      expect(
        await matched(indieOrJazz, match: SmartMatch.any),
        albums([0, 1, 4, 5, 8, 9, 12, 13, 16, 17, 20, 21]),
      );
    });

    test(
      'every set of up to three conditions, All and Any, as the facts say',
      () async {
        final sets = subsets(everyCondition, 3);
        expect(sets, hasLength(11 + 55 + 165));
        for (final conditions in sets) {
          for (final match in SmartMatch.values) {
            expect(
              await matched(conditions, match: match),
              expected(conditions, match: match),
              reason: '${match.name}: $conditions',
            );
          }
        }
      },
    );

    test('every condition at once, All and Any', () async {
      for (final match in SmartMatch.values) {
        expect(
          await matched(everyCondition, match: match),
          expected(everyCondition, match: match),
          reason: match.name,
        );
      }
      expect(await matched(everyCondition), isEmpty);
      expect(
        await matched(everyCondition, match: SmartMatch.any),
        hasLength(240),
      );
    });
  });

  group('sort and limit', () {
    Future<List<MediaId>> ordered(
      SmartSort sort, {
      List<SmartCondition> conditions = const [],
      int? limit,
      int seed = 0,
    }) async {
      final result = await watchSmartPlaylist(
        db,
        match: SmartMatch.all,
        conditions: conditions,
        sort: sort,
        limit: limit,
        seed: seed,
        clock: () => now,
      ).first;
      return [for (final track in result.tracks) track.id];
    }

    test('Newest first and oldest first follow the date added', () async {
      final newest = await ordered(SmartSort.newestFirst, limit: 3);
      expect(newest, [
        seedTrackId(23, 9),
        seedTrackId(23, 8),
        seedTrackId(23, 7),
      ]);
      final oldest = await ordered(SmartSort.oldestFirst, limit: 3);
      expect(oldest, [seedTrackId(0, 0), seedTrackId(0, 1), seedTrackId(0, 2)]);
    });

    test(
      'Title: A to Z with case and accents folded, tag edits applied',
      () async {
        final all = await watchSmartPlaylist(
          db,
          match: SmartMatch.all,
          conditions: const [],
          sort: SmartSort.title,
          clock: () => now,
        ).first;
        expect(all.tracks.first.title, seedOverrideTitle);
        for (var i = 1; i < all.tracks.length; i++) {
          expect(
            compareText(all.tracks[i - 1].title, all.tracks[i].title),
            lessThanOrEqualTo(0),
          );
        }
      },
    );

    test('Artist: by artist, then album order', () async {
      final byArtist = await ordered(SmartSort.artist, limit: 2);
      // "Brass Monsoon" (artist 3) sorts first, and of its albums (6–8)
      // "Copper Kettle" (7): its tracks 1 and 2.
      expect(byArtist, [seedTrackId(7, 0), seedTrackId(7, 1)]);
    });

    test('Most played and least played follow the recorded plays', () async {
      expect(await ordered(SmartSort.mostPlayed, limit: 4), [
        seedTrackId(0, 0), // 5
        seedTrackId(6, 4), // 4
        seedTrackId(0, 1), // 3, played after 20/0
        seedTrackId(20, 0), // 3
      ]);
      final least = await ordered(
        SmartSort.leastPlayed,
        conditions: const [PlayCountCondition(CountComparison.moreThan, 0)],
      );
      expect(least.take(2).toSet(), ids([(6, 5), (3, 2)]));
      expect(least.last, seedTrackId(0, 0));
    });

    test(
      'Random: the same order for the same playlist, another for another',
      () async {
        final a = await ordered(SmartSort.random, seed: 7);
        final again = await ordered(SmartSort.random, seed: 7);
        final other = await ordered(SmartSort.random, seed: 8);
        expect(a, again);
        expect(a.toSet(), hasLength(240));
        expect(a, isNot(other));
        expect(a, isNot(await ordered(SmartSort.title)));
        expect(await ordered(SmartSort.random, seed: 7, limit: 5), a.take(5));
      },
    );

    test(
      'Up to N songs: the first N in the sort; matched counts them all',
      () async {
        final result = await watchSmartPlaylist(
          db,
          match: SmartMatch.all,
          conditions: const [GenreCondition('Indie')],
          sort: SmartSort.newestFirst,
          limit: 25,
          clock: () => now,
        ).first;
        expect(result.matched, 60);
        expect(result.tracks, hasLength(25));
        expect(result.tracks.first.id, seedTrackId(20, 9));
        final few = await watchSmartPlaylist(
          db,
          match: SmartMatch.all,
          conditions: const [LikedCondition()],
          sort: SmartSort.title,
          limit: 50,
          clock: () => now,
        ).first;
        expect(few.matched, 4);
        expect(few.tracks, hasLength(4));
      },
    );

    test('every sort keeps every matched song once', () async {
      for (final sort in SmartSort.values) {
        final list = await ordered(sort);
        expect(list.toSet(), hasLength(240), reason: sort.name);
      }
    });
  });

  group('kept current', () {
    test(
      'a play, a like, a tag edit and Clear history each update the list',
      () async {
        final stream = watchSmartPlaylist(
          db,
          match: SmartMatch.any,
          conditions: const [
            PlayCountCondition(CountComparison.moreThan, 4),
            LikedCondition(),
            YearCondition(from: 1980, to: 1980),
          ],
          sort: SmartSort.title,
          clock: () => now,
        ).map((r) => {for (final t in r.tracks) t.id});
        final seen = <Set<MediaId>>[];
        final sub = stream.listen(seen.add);
        addTearDown(sub.cancel);

        Future<void> settle() => pumpEventQueue(times: 50);
        await settle();
        expect(seen.last, ids([(0, 0), (4, 4), (9, 1), (23, 9)]));

        // 6/4 has four plays; a fifth makes "more than 4".
        await DriftPlayEventRepository(db).record(
          trackId: seedTrackId(6, 4),
          playedAt: now,
          listened: const Duration(minutes: 1),
        );
        await settle();
        expect(seen.last, contains(seedTrackId(6, 4)));

        await DriftLikeRepository(db)
            .save(Like(trackId: seedTrackId(2, 2), likedAt: now));
        await settle();
        expect(seen.last, contains(seedTrackId(2, 2)));

        await DriftTrackRepository(db).saveOverride(
          TagOverride(trackId: seedTrackId(15, 3), year: 1980, updatedAt: now),
        );
        await settle();
        expect(seen.last, contains(seedTrackId(15, 3)));

        // Clear history (WI-045): no song has plays any more.
        await DriftPlayEventRepository(db).clear();
        await settle();
        expect(
          seen.last,
          ids([(0, 0), (4, 4), (9, 1), (23, 9), (2, 2), (15, 3)]),
        );
      },
    );

    test('a song that leaves the library leaves the list', () async {
      final stream = watchSmartPlaylist(
        db,
        match: SmartMatch.all,
        conditions: const [LikedCondition()],
        sort: SmartSort.title,
        clock: () => now,
      );
      final seen = <int>[];
      final sub = stream.listen((r) => seen.add(r.matched));
      addTearDown(sub.cancel);
      await pumpEventQueue(times: 50);
      await DriftTrackRepository(db).delete(seedTrackId(4, 4));
      await pumpEventQueue(times: 50);
      expect(seen.first, 4);
      expect(seen.last, 3);
    });
  });

  group('SQL', () {
    test('no conditions: no WHERE', () {
      final where = smartWhereSql(SmartMatch.all, const [], now);
      expect(where.sql, isEmpty);
      expect(where.variables, isEmpty);
    });

    test('values are bound, never written into the SQL', () {
      final where = smartWhereSql(SmartMatch.any, const [
        GenreCondition("Rock'n'roll; DROP TABLE tracks"),
        PlayCountCondition(CountComparison.fewerThan, 5),
      ], now);
      expect(where.sql, isNot(contains('DROP')));
      expect(where.sql, contains(' OR '));
      expect(where.variables, hasLength(2));
      expect(
        (where.variables.first as Variable<String>).value,
        "Rock'n'roll; DROP TABLE tracks",
      );
    });

    test('a genre with quotes still matches exactly', () async {
      await DriftTrackRepository(
        db,
      ).save(seedTrack(0, 0).copyWith(genre: "Rock'n'roll; DROP TABLE tracks"));
      expect(
        await matched(const [GenreCondition("Rock'n'roll; DROP TABLE tracks")]),
        ids([(0, 0)]),
      );
      expect(await matched(const []), hasLength(240));
    });
  });

  group('addedSince', () {
    final at = DateTime.utc(2026, 3, 31, 9, 30, 15, 250);

    test('days and weeks are whole days back', () {
      expect(
        addedSince(at, 3, PeriodUnit.days),
        DateTime.utc(2026, 3, 28, 9, 30, 15, 250),
      );
      expect(
        addedSince(at, 2, PeriodUnit.weeks),
        DateTime.utc(2026, 3, 17, 9, 30, 15, 250),
      );
    });

    test('months are calendar months, the day clamped to the month', () {
      expect(
        addedSince(at, 1, PeriodUnit.months),
        DateTime.utc(2026, 2, 28, 9, 30, 15, 250),
      );
      expect(
        addedSince(DateTime.utc(2028, 3, 31), 1, PeriodUnit.months),
        DateTime.utc(2028, 2, 29),
      );
      expect(
        addedSince(at, 6, PeriodUnit.months),
        DateTime.utc(2025, 9, 30, 9, 30, 15, 250),
      );
      expect(
        addedSince(DateTime.utc(2026, 1, 15), 13, PeriodUnit.months),
        DateTime.utc(2024, 12, 15),
      );
    });

    test('a local time counts from the same instant in UTC', () {
      final local = DateTime(2026, 3, 31, 12);
      expect(
        addedSince(local, 1, PeriodUnit.days),
        local.toUtc().subtract(const Duration(days: 1)),
      );
    });
  });
}
