// WI-031 AC1: Studio Home's daily mixes. Deterministic for a day and a
// library, no track twice in a mix, every mix full, none below 30 tracks.
// Fictional tracks only.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/home/presentation/shared/daily_mixes.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

const List<String> artists = [
  'Mira Solanke',
  'Juno Varela',
  'Brass Monsoon',
  'Élan Vital',
  'okonkwo bell',
];

/// Fictional track [n] with [genre], played [plays] times.
TrackPlays entry(int n, {String? genre, int plays = 0, String? artist}) =>
    TrackPlays(
      Track(
        id: MediaId.mediaStore(1000 + n),
        uri: 'content://media/external/audio/media/${1000 + n}',
        title: 'Song $n',
        artist: artist ?? artists[n % artists.length],
        artistId: MediaId.mediaStore(n % artists.length + 1),
        album: 'Album ${n ~/ 10}',
        albumId: MediaId.mediaStore(500 + n ~/ 10),
        genre: genre,
        duration: Duration(seconds: 150 + n % 90),
        dateAdded: DateTime.utc(2026, 1, 1),
        dateModified: DateTime.utc(2026, 1, 1),
      ),
      plays,
    );

/// [count] tracks numbered from [from], all in [genre].
List<TrackPlays> tracks(int count, {int from = 0, String? genre}) => [
  for (var n = from; n < from + count; n++) entry(n, genre: genre),
];

final DateTime day = DateTime(2026, 12, 1, 9, 30);

List<String> idsOf(DailyMix mix) => [for (final t in mix.tracks) t.id.value];

/// Every mix has [MixRules.tracksPerMix] different tracks, all from
/// [library].
void expectFullMixes(List<DailyMix> mixes, List<TrackPlays> library) {
  final known = {for (final e in library) e.track.id.value};
  expect(mixes.length, lessThanOrEqualTo(MixRules.maxMixes));
  for (final mix in mixes) {
    expect(mix.tracks, hasLength(MixRules.tracksPerMix), reason: mix.id);
    expect(
      idsOf(mix).toSet(),
      hasLength(MixRules.tracksPerMix),
      reason: '${mix.id} has a track twice',
    );
    expect(known.containsAll(idsOf(mix)), isTrue, reason: mix.id);
  }
  expect({for (final m in mixes) m.id}, hasLength(mixes.length));
}

/// A library of [size] tracks in a few made-up shapes.
List<TrackPlays> library(int size, int shape) {
  const genres = ['Jazz', 'Indie', 'Folk', 'Ambient', 'Soul', 'Rock', 'Pop'];
  return [
    for (var n = 0; n < size; n++)
      entry(
        n,
        genre: switch (shape) {
          0 => null, // no tags
          1 => 'Jazz', // one genre
          2 => genres[n % genres.length], // seven even genres
          3 => n % 3 == 0 ? null : genres[n % 4], // mixed, some untagged
          _ => genres[(n * n) % 5], // uneven
        },
        plays: (n * 7) % 5 == 0 ? n % 13 : 0,
      ),
  ];
}

void main() {
  group('minimum library size', () {
    test('fewer than 30 tracks: no mixes (Home hides the section)', () {
      for (final size in [0, 1, 10, 25, 29]) {
        expect(dailyMixes(tracks(size), day), isEmpty, reason: '$size');
        expect(dailyMixes(tracks(size, genre: 'Jazz'), day), isEmpty);
      }
    });

    test('30 tracks: at least one mix, also without genre tags', () {
      expect(dailyMixes(tracks(30), day), hasLength(1));
      expect(dailyMixes(tracks(30, genre: 'Jazz'), day), hasLength(1));
    });

    test('a track listed twice counts once', () {
      final list = [...tracks(29), entry(0, plays: 3)];

      expect(dailyMixes(list, day), isEmpty);
    });

    test('the rules: up to 6 mixes of 25 tracks, from 30 tracks', () {
      expect(MixRules.maxMixes, 6);
      expect(MixRules.tracksPerMix, 25);
      expect(MixRules.minLibraryTracks, 30);
    });
  });

  group('no duplicates, every mix full', () {
    test('in every library shape and size', () {
      for (final size in [30, 31, 49, 50, 74, 75, 99, 151, 240, 1000]) {
        for (var shape = 0; shape < 5; shape++) {
          final list = library(size, shape);
          final mixes = dailyMixes(list, day);

          expect(mixes, isNotEmpty, reason: 'size $size, shape $shape');
          expectFullMixes(mixes, list);
        }
      }
    });

    test('mixes share no track when the library has room', () {
      // Six genres of 30 tracks: six genre mixes, all different tracks.
      const genres = ['Jazz', 'Indie', 'Folk', 'Ambient', 'Soul', 'Rock'];
      final list = [
        for (final (i, genre) in genres.indexed)
          ...tracks(30, from: i * 30, genre: genre),
      ];
      final mixes = dailyMixes(list, day);

      expect(mixes, hasLength(6));
      final all = [for (final mix in mixes) ...idsOf(mix)];
      expect(all.toSet(), hasLength(all.length));
    });

    test('library mixes share no track', () {
      final mixes = dailyMixes(tracks(200), day);

      expect(mixes, hasLength(6));
      final all = [for (final mix in mixes) ...idsOf(mix)];
      expect(all.toSet(), hasLength(6 * 25));
    });

    test('library mixes need 25 tracks in no mix yet', () {
      expect(dailyMixes(tracks(74), day), hasLength(2));
      expect(dailyMixes(tracks(75), day), hasLength(3));
      expect(dailyMixes(tracks(1000), day), hasLength(6));
    });
  });

  group('deterministic', () {
    test('the same day and library give the same mixes', () {
      for (var shape = 0; shape < 5; shape++) {
        final list = library(240, shape);

        expect(dailyMixes(list, day), dailyMixes(list, day));
      }
    });

    test('any time of the same day gives the same mixes', () {
      final list = library(240, 2);
      final morning = dailyMixes(list, DateTime(2026, 12, 1, 0, 0));

      expect(dailyMixes(list, DateTime(2026, 12, 1, 23, 59, 59)), morning);
      expect(dailyMixes(list, day), morning);
    });

    test('the order the library arrives in does not matter', () {
      final list = library(240, 3);
      final shuffled = [...list]..shuffle(math.Random(7));

      expect(dailyMixes(shuffled, day), dailyMixes(list, day));
      expect(dailyMixes(list.reversed.toList(), day), dailyMixes(list, day));
    });

    test('the next day brings different mixes', () {
      for (var shape = 0; shape < 5; shape++) {
        final list = library(240, shape);
        final today = dailyMixes(list, day);
        final tomorrow = dailyMixes(list, DateTime(2026, 12, 2, 9, 30));

        expect(tomorrow, isNot(today), reason: 'shape $shape');
        expect([for (final m in tomorrow) m.id], [for (final m in today) m.id]);
      }
    });

    test('known values: the draw does not depend on the platform', () {
      // Pinned once (WI-031) and checked against a separate Python
      // version of the same hash and draw: a change shows up here.
      final mixes = dailyMixes(tracks(30), DateTime(2026, 12, 1));

      expect(idsOf(mixes.single).take(5), [
        'ms:1021',
        'ms:1017',
        'ms:1010',
        'ms:1019',
        'ms:1012',
      ]);
    });
  });

  group('genre mixes', () {
    test('a genre needs 10 tracks; folded spellings are one genre, named as '
        'most of its tracks spell it', () {
      final list = [
        ...tracks(8, genre: 'Jazz'),
        ...tracks(3, from: 8, genre: 'jazz'),
        ...tracks(9, from: 11, genre: 'Folk'),
        ...tracks(20, from: 20, genre: 'Électro'),
        ...tracks(5, from: 40, genre: 'electro'),
        ...tracks(5, from: 45, genre: '  '),
      ];
      final mixes = dailyMixes(list, day);

      expect(
        [for (final m in mixes) m.kind],
        [const GenreMixKind('Électro'), const GenreMixKind('Jazz')],
      );
      expect([for (final m in mixes) m.id], ['genre:electro', 'genre:jazz']);
    });

    test('the genres played most come first, then the larger, then A to Z', () {
      final list = [
        ...tracks(10, genre: 'Folk'),
        ...tracks(12, from: 10, genre: 'Ambient'),
        ...tracks(12, from: 22, genre: 'Soul'),
        for (var n = 34; n < 44; n++) entry(n, genre: 'Jazz', plays: 1),
      ];
      final mixes = dailyMixes(list, day);

      expect(
        [for (final m in mixes) (m.kind as GenreMixKind).genre],
        ['Jazz', 'Ambient', 'Soul', 'Folk'],
      );
    });

    test('at most six genre mixes', () {
      final list = [
        for (var g = 0; g < 9; g++) ...tracks(12, from: g * 12, genre: 'G$g'),
      ];

      expect(dailyMixes(list, day), hasLength(6));
    });

    test('a genre of 25 or more fills its mix from the genre', () {
      final list = [...tracks(40, genre: 'Jazz'), ...tracks(40, from: 40)];
      final jazz = dailyMixes(list, day).first;

      expect(jazz.kind, const GenreMixKind('Jazz'));
      expect(jazz.tracks.every((t) => t.genre == 'Jazz'), isTrue);
    });

    test('a small genre is topped up from tracks in no genre mix first', () {
      final list = [
        ...tracks(12, genre: 'Jazz'),
        ...tracks(30, from: 12, genre: 'Folk'),
        ...tracks(13, from: 42),
      ];
      final mixes = dailyMixes(list, day);
      final jazz = mixes.singleWhere(
        (m) => m.kind == const GenreMixKind('Jazz'),
      );

      expect(jazz.tracks.where((t) => t.genre == 'Jazz'), hasLength(12));
      // The 13 untagged tracks top it up; Folk keeps its own.
      expect(jazz.tracks.where((t) => t.genre == null), hasLength(13));
    });

    test('genre mixes come before library mixes, which use what is left', () {
      final list = [...tracks(30, genre: 'Jazz'), ...tracks(60, from: 30)];
      final mixes = dailyMixes(list, day);

      expect(
        [for (final m in mixes) m.kind],
        [
          const GenreMixKind('Jazz'),
          const LibraryMixKind(1),
          const LibraryMixKind(2),
        ],
      );
      expect(
        [for (final m in mixes) m.id],
        ['genre:jazz', 'library:1', 'library:2'],
      );
    });
  });

  group('play counts', () {
    test('a favourite is in its genre mix on most days; unplayed tracks '
        'still turn up', () {
      final list = [
        entry(0, genre: 'Jazz', plays: 100),
        for (var n = 1; n < 100; n++) entry(n, genre: 'Jazz'),
      ];
      var favourite = 0;
      final seen = <String>{};
      const days = 60;
      for (var d = 0; d < days; d++) {
        final mix = dailyMixes(list, DateTime(2026, 1, 1 + d)).first;
        if (idsOf(mix).contains('ms:1000')) favourite++;
        seen.addAll(idsOf(mix));
      }

      expect(favourite, greaterThanOrEqualTo(days * 0.9));
      expect(seen.length, greaterThan(90));
    });

    test('tracks played more are drawn more often', () {
      final list = [
        for (var n = 0; n < 50; n++) entry(n, genre: 'Jazz', plays: 9),
        for (var n = 50; n < 150; n++) entry(n, genre: 'Jazz'),
      ];
      var played = 0;
      const days = 30;
      for (var d = 0; d < days; d++) {
        final mix = dailyMixes(list, DateTime(2026, 3, 1 + d)).first;
        played += mix.tracks
            .where((t) => t.id.value.compareTo('ms:1050') < 0)
            .length;
      }

      // A third of the genre, but well over half of the picks.
      expect(played / (days * 25), greaterThan(0.6));
    });
  });

  group('what a mix shows', () {
    test('lead artists: most tracks first, then A to Z, at most three', () {
      final list = [
        for (var n = 0; n < 10; n++) entry(n, genre: 'Jazz', artist: 'Zed'),
        for (var n = 10; n < 18; n++) entry(n, genre: 'Jazz', artist: 'bea'),
        for (var n = 18; n < 26; n++) entry(n, genre: 'Jazz', artist: 'Ana'),
        for (var n = 26; n < 30; n++) entry(n, genre: 'Jazz', artist: 'Cy'),
      ];
      final mix = dailyMixes(list, day).single;
      final counts = <String, int>{};
      for (final t in mix.tracks) {
        counts.update(t.artist, (c) => c + 1, ifAbsent: () => 1);
      }

      expect(mix.leadArtists, hasLength(3));
      final expected = counts.keys.toList()
        ..sort((a, b) {
          final byCount = counts[b]!.compareTo(counts[a]!);
          return byCount != 0
              ? byCount
              : a.toLowerCase().compareTo(b.toLowerCase());
        });
      expect(mix.leadArtists, expected.take(3));
    });

    test('duration is the sum of its tracks', () {
      final mix = dailyMixes(tracks(30), day).single;

      expect(
        mix.duration,
        mix.tracks.fold(Duration.zero, (s, t) => s + t.duration),
      );
    });
  });
}
