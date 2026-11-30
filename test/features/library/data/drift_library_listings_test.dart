// Library lists and their orders on the seeded library (WI-023, AC1).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/playlist_summary.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

import 'seeded_library.dart';

void main() {
  late AppDatabase db;
  late DriftLibraryListings listings;

  setUp(() async {
    db = await openSeededLibrary();
    listings = DriftLibraryListings(db);
  });

  tearDown(() => db.close());

  List<MediaId> ids(List<Track> tracks) => [for (final t in tracks) t.id];

  test('the seed has at least 200 tracks', () {
    expect(seedTracks.length, greaterThanOrEqualTo(200));
  });

  group('songs', () {
    test('A–Z by title, accents and case folded, tag edits applied', () async {
      final songs = await listings.songs(LibrarySort.alphabetical).first;

      expect(songs, hasLength(240));
      expect(songs.first.id, seedTrackId(10, 9));
      expect(songs.first.title, seedOverrideTitle);
      final keys = [for (final t in songs) sortKeyOf(t.title)];
      expect(keys, orderedEquals([...keys]..sort()));
      // "Óvalo" sorts with the o's, before "Quay".
      final lastOvalo = songs.lastIndexWhere((t) => t.title.startsWith('Ó'));
      final firstQuay = songs.indexWhere((t) => t.title.startsWith('Quay'));
      expect(lastOvalo, lessThan(firstQuay));
    });

    test('recent: last played first, then the newest added', () async {
      final songs = await listings.songs(LibrarySort.recent).first;

      expect(ids(songs.take(8).toList()), [
        seedTrackId(3, 2),
        seedTrackId(12, 9),
        seedTrackId(6, 4),
        seedTrackId(0, 1),
        seedTrackId(0, 0),
        seedTrackId(6, 5),
        seedTrackId(20, 0),
        seedTrackId(23, 9),
      ]);
      final unplayed = songs.skip(7).toList();
      for (var i = 1; i < unplayed.length; i++) {
        expect(
          unplayed[i - 1].dateAdded.isBefore(unplayed[i].dateAdded),
          isFalse,
        );
      }
    });

    test('artist: artist, album, disc and track number', () async {
      final songs = await listings.songs(LibrarySort.artist).first;

      // Brass Monsoon (B) first; its albums A–Z: Copper Kettle (album 7).
      expect(songs.first.id, seedTrackId(7, 0));
      final artistKeys = [for (final t in songs) sortKeyOf(t.artist)];
      expect(artistKeys, orderedEquals([...artistKeys]..sort()));
      // Élan Vital sorts between Brass Monsoon and Halden Reyes.
      expect(songs[30].artist, 'Élan Vital');
      // Album 3 has two discs, numbered 1–5 each.
      final nightBus = songs.where((t) => t.albumId == seedAlbumId(3));
      expect(ids(nightBus.toList()), [
        for (var n = 0; n < 10; n++) seedTrackId(3, n),
      ]);
    });

    test('date added: newest first', () async {
      final songs = await listings.songs(LibrarySort.dateAdded).first;

      expect(songs.first.id, seedTrackId(23, 9));
      expect(songs.last.id, seedTrackId(0, 0));
    });

    test('a new play moves a song to the top of recent', () async {
      final updates = listings.songs(LibrarySort.recent).map(ids);
      final expectation = expectLater(
        updates,
        emitsInOrder([
          predicate<List<MediaId>>((l) => l.first == seedTrackId(3, 2)),
          predicate<List<MediaId>>((l) => l.first == seedTrackId(1, 0)),
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await db
          .into(db.playEvents)
          .insert(
            PlayEventsCompanion.insert(
              trackId: seedTrackId(1, 0).value,
              playedAt: seedPlaysStart.add(const Duration(days: 1)),
              listenedMs: 60000,
            ),
          );
      await expectation;
    });

    test('a tag edit re-sorts A–Z', () async {
      final updates = listings.songs(LibrarySort.alphabetical);
      final expectation = expectLater(
        updates,
        emitsInOrder([
          predicate<List<Track>>((l) => l.first.title == seedOverrideTitle),
          predicate<List<Track>>((l) => l.first.title == 'Aaa first'),
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await DriftTrackRepository(db).saveOverride(
        TagOverride(
          trackId: seedTrackId(5, 5),
          title: 'Aaa first',
          updatedAt: seedPlaysStart,
        ),
      );
      await expectation;
    });
  });

  group('albums', () {
    test('A–Z by title', () async {
      final albums = await listings.albums(LibrarySort.alphabetical).first;

      expect(albums, hasLength(24));
      expect(albums.first.title, 'Borrowed Sunlight');
      final titles = [for (final a in albums) a.title];
      expect(titles.indexOf('Écume'), titles.indexOf('Demos') + 1);
      expect(titles.indexOf('Glass Elevator'), titles.indexOf('Écume') + 1);
    });

    test('recent: album with the last played track first', () async {
      final albums = await listings.albums(LibrarySort.recent).first;

      expect(
        [for (final a in albums.take(7)) a.id],
        [
          seedAlbumId(3),
          seedAlbumId(12),
          seedAlbumId(6),
          seedAlbumId(0),
          seedAlbumId(20),
          seedAlbumId(23),
          seedAlbumId(22),
        ],
      );
    });

    test('artist: artist, then title', () async {
      final albums = await listings.albums(LibrarySort.artist).first;

      expect(
        [for (final a in albums.take(6)) a.title],
        [
          'Copper Kettle',
          'Monsoon Letters',
          'Second Summer',
          'Écume',
          'Marine Drive',
          'Velvet Static',
        ],
      );
    });

    test('date added: the album with the newest track first', () async {
      final albums = await listings.albums(LibrarySort.dateAdded).first;

      expect(
        [for (final a in albums) a.id],
        [for (var k = 23; k >= 0; k--) seedAlbumId(k)],
      );
    });
  });

  group('artists', () {
    test('A–Z by name, case and accents folded', () async {
      final artists = await listings.artists(LibrarySort.alphabetical).first;

      expect(
        [for (final a in artists) a.name],
        [
          'Brass Monsoon',
          'Élan Vital',
          'Halden Reyes',
          'Juno Varela',
          'Little Ember Choir',
          'Mira Solanke',
          'okonkwo bell',
          'The Slow Tuesdays',
        ],
      );
    });

    test('recent, then date added for artists never played', () async {
      final artists = await listings.artists(LibrarySort.recent).first;

      expect(
        [for (final a in artists) a.id],
        [
          for (final n in [2, 5, 3, 1, 7, 8, 6, 4]) seedArtistId(n),
        ],
      );
    });

    test('date added: the artist with the newest track first', () async {
      final artists = await listings.artists(LibrarySort.dateAdded).first;

      expect(
        [for (final a in artists) a.id],
        [for (var n = 8; n >= 1; n--) seedArtistId(n)],
      );
    });

    test('the artist order is not offered', () {
      expect(() => listings.artists(LibrarySort.artist), throwsArgumentError);
    });
  });

  group('playlists', () {
    List<String> names(List<PlaylistSummary> list) => [
      for (final p in list) p.playlist.name,
    ];

    test('recent: last changed first, with entry counts', () async {
      final playlists = await listings.playlists(LibrarySort.recent).first;

      expect(names(playlists), [
        'Late shift',
        'Monday, gently',
        'rain on the window',
        'Long drive',
      ]);
      expect([for (final p in playlists) p.trackCount], [null, 4, 0, 2]);
      expect(playlists.first.playlist.isSmart, isTrue);
    });

    test('A–Z and date added', () async {
      expect(names(await listings.playlists(LibrarySort.alphabetical).first), [
        'Late shift',
        'Long drive',
        'Monday, gently',
        'rain on the window',
      ]);
      expect(names(await listings.playlists(LibrarySort.dateAdded).first), [
        'Late shift',
        'rain on the window',
        'Long drive',
        'Monday, gently',
      ]);
    });

    test('the artist order is not offered', () {
      expect(() => listings.playlists(LibrarySort.artist), throwsArgumentError);
    });
  });

  test('genres A–Z with their track counts', () async {
    final genres = await listings.genres().first;

    expect(
      [for (final g in genres) (g.name, g.trackCount)],
      [('Ambient', 60), ('Folk', 50), ('Indie', 60), ('Jazz', 60)],
    );
  });

  group('recently added', () {
    test('the newest tracks, newest first', () async {
      final tracks = await listings.recentlyAdded(limit: 5).first;

      expect(ids(tracks), [for (var n = 9; n >= 5; n--) seedTrackId(23, n)]);
    });

    test('a limit below 1 is refused', () {
      expect(() => listings.recentlyAdded(limit: 0), throwsArgumentError);
    });
  });
}
