// Album, artist and genre queries on the seeded library (WI-023, AC1).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_collection_queries.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

import 'seeded_library.dart';

void main() {
  late AppDatabase db;
  late DriftCollectionQueries queries;

  setUp(() async {
    db = await openSeededLibrary();
    queries = DriftCollectionQueries(db);
  });

  tearDown(() => db.close());

  List<MediaId> ids(List<Track> tracks) => [for (final t in tracks) t.id];

  group('album', () {
    test('the album, or null when it is not in the library', () async {
      final album = await queries.album(seedAlbumId(0)).first;
      expect(album?.title, 'Low Tide Radio');
      expect(album?.trackCount, 10);
      expect(await queries.album(MediaId.mediaStore(999)).first, isNull);
    });

    test('tracks by disc and track number', () async {
      expect(ids(await queries.albumTracks(seedAlbumId(3)).first), [
        for (var n = 0; n < 10; n++) seedTrackId(3, n),
      ]);
    });

    test('unnumbered tracks follow the numbered ones, A–Z', () async {
      // Album 2: odd tracks have no number; their titles start Óvalo,
      // Arcade, Static, Velvet and Ember.
      expect(ids(await queries.albumTracks(seedAlbumId(2)).first), [
        for (final n in [0, 2, 4, 6, 8, 3, 9, 1, 5, 7]) seedTrackId(2, n),
      ]);
    });
  });

  group('artist', () {
    test('the artist, or null when it is not in the library', () async {
      final artist = await queries.artist(seedArtistId(5)).first;
      expect(artist?.name, 'Élan Vital');
      expect(artist?.albumCount, 3);
      expect(await queries.artist(MediaId.mediaStore(999)).first, isNull);
    });

    test('albums newest year first, no year last', () async {
      final albums = await queries.artistAlbums(seedArtistId(2)).first;
      expect(
        [for (final a in albums) (a.title, a.year)],
        [
          ('Glass Elevator', 2014),
          ('Night Bus to Nowhere', 2013),
          ('Paper Moons', null),
        ],
      );
    });

    test('popular: most played, then never-played tracks A–Z', () async {
      final popular = await queries
          .artistPopularTracks(seedArtistId(1), limit: 3)
          .first;

      final unplayed =
          seedTracks
              .where((t) => t.artistId == seedArtistId(1))
              .where((t) => t.id != seedTrackId(0, 0))
              .where((t) => t.id != seedTrackId(0, 1))
              .toList()
            ..sort((a, b) => compareText(a.title, b.title));
      expect(ids(popular), [
        seedTrackId(0, 0),
        seedTrackId(0, 1),
        unplayed.first.id,
      ]);
    });

    test('every track by album, disc and number', () async {
      final tracks = await queries.artistTracks(seedArtistId(2)).first;

      // Glass Elevator (4), Night Bus to Nowhere (3), Paper Moons (5).
      expect(ids(tracks), [
        for (final album in [4, 3, 5])
          for (var n = 0; n < 10; n++) seedTrackId(album, n),
      ]);
    });

    test('a limit below 1 is refused', () {
      expect(
        () => queries.artistPopularTracks(seedArtistId(1), limit: 0),
        throwsArgumentError,
      );
    });
  });

  group('genre', () {
    test('tracks by artist, album and number', () async {
      final tracks = await queries.genreTracks('Folk').first;

      expect(tracks, hasLength(50));
      expect(tracks.first.id, seedTrackId(19, 0));
      expect(tracks.every((t) => t.genre == 'Folk'), isTrue);
      final artistKeys = [for (final t in tracks) sortKeyOf(t.artist)];
      expect(artistKeys, orderedEquals([...artistKeys]..sort()));
    });

    test('popular: plays, then the last play breaks a tie', () async {
      // 0/1 and 20/0 have 3 plays each; 0/1 was played later.
      expect(ids(await queries.genrePopularTracks('Indie', limit: 4).first), [
        seedTrackId(0, 0),
        seedTrackId(0, 1),
        seedTrackId(20, 0),
        seedTrackId(12, 9),
      ]);
    });

    test('new albums: the album with the newest track first', () async {
      final albums = await queries.genreNewAlbums('Indie', limit: 3).first;
      expect(
        [for (final a in albums) a.id],
        [seedAlbumId(20), seedAlbumId(16), seedAlbumId(12)],
      );
    });

    test('artists: most tracks in the genre first, then A–Z', () async {
      final updates = queries
          .genreArtists('Ambient')
          .map((artists) => [for (final a in artists) a.name]);
      final expectation = expectLater(
        updates,
        emitsInOrder([
          [
            'Brass Monsoon',
            'Élan Vital',
            'Halden Reyes',
            'Little Ember Choir',
            'Mira Solanke',
            'The Slow Tuesdays',
          ],
          [
            'The Slow Tuesdays',
            'Brass Monsoon',
            'Élan Vital',
            'Halden Reyes',
            'Little Ember Choir',
            'Mira Solanke',
          ],
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      // One more Ambient track by The Slow Tuesdays (artist 4).
      final extra = seedTrack(10, 0).copyWith(
        id: MediaId.mediaStore(5000),
        uri: 'content://media/external/audio/media/5000',
      );
      await db.into(db.tracks).insert(trackRowFor(extra));
      await expectation;
    });

    test('an unknown genre lists nothing', () async {
      expect(await queries.genreTracks('Polka').first, isEmpty);
      expect(await queries.genreArtists('Polka').first, isEmpty);
      expect(await queries.genreNewAlbums('Polka').first, isEmpty);
      expect(await queries.genrePopularTracks('Polka').first, isEmpty);
    });
  });
}
