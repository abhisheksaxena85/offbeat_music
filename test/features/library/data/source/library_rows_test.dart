import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';

import 'fake_music_source.dart';

void main() {
  group('trackRowFor', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('equals the row the database returns for the same track', () async {
      // Local time with microseconds: the stored form is UTC, whole ms.
      final track = sourceTrack(
        42,
        dateAdded: DateTime(2026, 5, 4, 3, 2, 1, 456, 789),
      ).copyWith(bitsPerSample: 24, albumArtist: 'Mira Solanke');
      await DriftTrackRepository(db).save(track);

      final stored = await db.select(db.tracks).getSingle();

      expect(trackRowFor(track), stored);
    });

    test('differs when any value differs', () {
      final track = sourceTrack(1);
      expect(trackRowFor(track), trackRowFor(sourceTrack(1)));
      expect(
        trackRowFor(track),
        isNot(trackRowFor(track.copyWith(sizeBytes: 1))),
      );
      expect(
        trackRowFor(track),
        isNot(
          trackRowFor(
            track.copyWith(dateModified: track.dateModified.add(_ms)),
          ),
        ),
      );
    });
  });

  group('LibraryCollections', () {
    TrackRow row(
      int id, {
      int album = 10,
      int? artist,
      String? artistName,
      String? albumTitle,
      String? albumArtist,
      String? genre = 'Indie',
      int? year = 2025,
      String? folderPath,
    }) => trackRowFor(
      sourceTrack(
        id,
        album: album,
        artist: artist,
        artistName: artistName,
        albumTitle: albumTitle,
        albumArtist: albumArtist,
        genre: genre,
        year: year,
        folderPath: folderPath,
      ),
    );

    test('an album takes its album-artist tag and the latest year', () {
      final collections = LibraryCollections.of([
        row(
          1,
          artist: 7,
          artistName: 'Mira Solanke',
          albumArtist: 'Mira Solanke',
          year: 2023,
        ),
        row(
          2,
          artist: 8,
          artistName: 'Mira & The Quiet Coast',
          albumArtist: 'Mira Solanke',
          year: 2025,
        ),
        row(
          3,
          artist: 7,
          artistName: 'Mira Solanke',
          albumArtist: null,
          year: null,
        ),
      ]);

      final album = collections.albums['ms:10']!;
      expect(album.artist, 'Mira Solanke');
      expect(album.artistId, 'ms:7');
      expect(album.year, 2025);
      expect(album.trackCount, 3);
    });

    test('a compilation whose album artist is no track artist uses the most common artist id', () {
      final collections = LibraryCollections.of([
        row(1, artist: 7, albumArtist: 'Various'),
        row(2, artist: 8, albumArtist: 'Various'),
        row(3, artist: 8, albumArtist: 'Various'),
      ]);

      final album = collections.albums['ms:10']!;
      expect(album.artist, 'Various');
      expect(album.artistId, 'ms:8');
    });

    test('without album-artist tags, the most common track artist; no years, no year', () {
      final collections = LibraryCollections.of([
        row(1, artist: 7, artistName: 'A', year: null),
        row(2, artist: 8, artistName: 'B', year: null),
        row(3, artist: 8, artistName: 'B', year: null),
      ]);

      final album = collections.albums['ms:10']!;
      expect((album.artist, album.artistId, album.year), ('B', 'ms:8', null));
    });

    test('ties resolve the same way whatever the input order', () {
      final rows = [
        row(1, albumTitle: 'Low Tide Radio'),
        row(2, albumTitle: 'Low Tide Radio (Deluxe)'),
        row(3, artist: 9, artistName: 'Other'),
      ];
      final forward = LibraryCollections.of(rows);
      final backward = LibraryCollections.of(rows.reversed);

      expect(forward.albums, backward.albums);
      expect(forward.artists, backward.artists);
      // Track 1 comes first in disc / track-number order.
      expect(forward.albums['ms:10']!.title, 'Low Tide Radio');
    });

    test('an artist counts its tracks and distinct albums', () {
      final collections = LibraryCollections.of([
        row(1, album: 10, artist: 7),
        row(2, album: 10, artist: 7),
        row(3, album: 11, artist: 7),
        row(4, album: 12, artist: 8),
      ]);

      final artist = collections.artists['ms:7']!;
      expect((artist.trackCount, artist.albumCount), (3, 2));
      expect(collections.artists.keys.toSet(), {'ms:7', 'ms:8'});
    });

    test('genres are kept as written; blank and missing ones are left out', () {
      final collections = LibraryCollections.of([
        row(1, genre: 'Indie'),
        row(2, genre: 'indie'),
        row(3, genre: 'Indie'),
        row(4, genre: '  '),
        row(5, genre: null),
      ]);

      expect(
        collections.genres.map((name, g) => MapEntry(name, g.trackCount)),
        {'Indie': 2, 'indie': 1},
      );
    });

    test('folders include each enclosing folder with no tracks of its own', () {
      final collections = LibraryCollections.of([
        row(1, folderPath: 'Music/Mira/Low Tide'),
        row(2, folderPath: 'Music/Mira/Low Tide'),
        row(3, folderPath: 'Music'),
        row(4, folderPath: 'Download'),
        trackRowFor(sourceTrack(5)).copyWith(folderPath: const Value(null)),
      ]);

      expect(
        collections.folders.map((path, f) => MapEntry(path, f.trackCount)),
        {'Music/Mira/Low Tide': 2, 'Music/Mira': 0, 'Music': 1, 'Download': 1},
      );
    });

    test('the same folder on two volumes stays two folders (WI-022)', () {
      final collections = LibraryCollections.of([
        row(1, folderPath: 'external_primary/Music/Low Tide'),
        row(2, folderPath: '1234-abcd/Music/Low Tide'),
        row(3, folderPath: '1234-abcd'),
      ]);

      expect(
        collections.folders.map((path, f) => MapEntry(path, f.trackCount)),
        {
          'external_primary/Music/Low Tide': 1,
          'external_primary/Music': 0,
          'external_primary': 0,
          '1234-abcd/Music/Low Tide': 1,
          '1234-abcd/Music': 0,
          '1234-abcd': 1,
        },
      );
    });

    test('no tracks, no collections', () {
      final collections = LibraryCollections.of(const []);
      expect(collections.albums, isEmpty);
      expect(collections.artists, isEmpty);
      expect(collections.genres, isEmpty);
      expect(collections.folders, isEmpty);
    });
  });
}

const Duration _ms = Duration(milliseconds: 1);
