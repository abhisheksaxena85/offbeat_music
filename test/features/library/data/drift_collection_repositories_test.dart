// CRUD tests (AC1) for the albums, artists, genres and folders repositories
// on an in-memory database. Fictional names from the design's sample library.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_album_repository.dart';
import 'package:offbeat_music/features/library/data/drift_artist_repository.dart';
import 'package:offbeat_music/features/library/data/drift_folder_repository.dart';
import 'package:offbeat_music/features/library/data/drift_genre_repository.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/folder.dart';
import 'package:offbeat_music/features/library/domain/genre.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  group('albums', () {
    late DriftAlbumRepository repository;
    setUp(() => repository = DriftAlbumRepository(db));

    final lowTide = Album(
      id: MediaId.mediaStore(31),
      title: 'Low Tide Radio',
      artist: 'Mira Solanke',
      artistId: MediaId.mediaStore(7),
      year: 2025,
      trackCount: 11,
    );
    final harbour = Album(
      id: MediaId.mediaStore(32),
      title: 'Harbour Lights',
      artist: 'The Quiet Coast',
      artistId: MediaId.mediaStore(8),
      trackCount: 9,
    );

    test('create, then read by id and in all', () async {
      await repository.save(lowTide);
      await repository.save(harbour);

      expect(await repository.byId(lowTide.id), lowTide);
      expect(await repository.byId(harbour.id), harbour);
      expect(await repository.byId(MediaId.mediaStore(99)), isNull);
      expect(await repository.all(), unorderedEquals([lowTide, harbour]));
    });

    test(
      'update replaces every field, including a year that becomes null',
      () async {
        await repository.save(lowTide);
        final updated = Album(
          id: lowTide.id,
          title: 'Low Tide Radio (Deluxe)',
          artist: 'Mira Solanke & The Tides',
          artistId: MediaId.mediaStore(9),
          trackCount: 14,
        );

        await repository.save(updated);

        expect(await repository.byId(lowTide.id), updated);
        expect(await repository.all(), hasLength(1));
      },
    );

    test('delete removes the album and reports whether it existed', () async {
      await repository.save(lowTide);

      expect(await repository.delete(lowTide.id), isTrue);
      expect(await repository.byId(lowTide.id), isNull);
      expect(await repository.delete(lowTide.id), isFalse);
    });
  });

  group('artists', () {
    late DriftArtistRepository repository;
    setUp(() => repository = DriftArtistRepository(db));

    final mira = Artist(
      id: MediaId.mediaStore(7),
      name: 'Mira Solanke',
      albumCount: 2,
      trackCount: 19,
    );
    final coast = Artist(
      id: MediaId.mediaStore(8),
      name: 'The Quiet Coast',
      albumCount: 1,
      trackCount: 9,
    );

    test('create, then read by id and in all', () async {
      await repository.save(mira);
      await repository.save(coast);

      expect(await repository.byId(mira.id), mira);
      expect(await repository.byId(MediaId.mediaStore(99)), isNull);
      expect(await repository.all(), unorderedEquals([mira, coast]));
    });

    test('update replaces every field', () async {
      await repository.save(mira);
      final updated = Artist(
        id: mira.id,
        name: 'Mira Solanke Trio',
        albumCount: 3,
        trackCount: 27,
      );

      await repository.save(updated);

      expect(await repository.byId(mira.id), updated);
      expect(await repository.all(), hasLength(1));
    });

    test('delete removes the artist and reports whether it existed', () async {
      await repository.save(mira);

      expect(await repository.delete(mira.id), isTrue);
      expect(await repository.byId(mira.id), isNull);
      expect(await repository.delete(mira.id), isFalse);
    });
  });

  group('genres', () {
    late DriftGenreRepository repository;
    setUp(() => repository = DriftGenreRepository(db));

    const indie = Genre(name: 'Indie', trackCount: 42);
    const ambient = Genre(name: 'Ambient', trackCount: 7);

    test('create, then read by name and in all', () async {
      await repository.save(indie);
      await repository.save(ambient);

      expect(await repository.byName('Indie'), indie);
      // Names match exactly, as written in the tags.
      expect(await repository.byName('indie'), isNull);
      expect(await repository.all(), unorderedEquals([indie, ambient]));
    });

    test('update replaces the track count', () async {
      await repository.save(indie);

      await repository.save(const Genre(name: 'Indie', trackCount: 43));

      expect(
        await repository.byName('Indie'),
        const Genre(name: 'Indie', trackCount: 43),
      );
      expect(await repository.all(), hasLength(1));
    });

    test('delete removes the genre and reports whether it existed', () async {
      await repository.save(indie);

      expect(await repository.delete('Indie'), isTrue);
      expect(await repository.byName('Indie'), isNull);
      expect(await repository.delete('Indie'), isFalse);
    });
  });

  group('folders', () {
    late DriftFolderRepository repository;
    setUp(() => repository = DriftFolderRepository(db));

    final album = Folder(
      path: Folder.normalizePath('Music/Mira Solanke/Low Tide Radio/'),
      trackCount: 11,
    );
    const music = Folder(path: 'Music', trackCount: 3);

    test('create, then read by path and in all', () async {
      await repository.save(album);
      await repository.save(music);

      expect(
        await repository.byPath('Music/Mira Solanke/Low Tide Radio'),
        album,
      );
      expect(await repository.byPath('Music/Mira Solanke'), isNull);
      expect(await repository.all(), unorderedEquals([album, music]));
    });

    test('update replaces the track count', () async {
      await repository.save(music);

      await repository.save(const Folder(path: 'Music', trackCount: 4));

      expect(
        await repository.byPath('Music'),
        const Folder(path: 'Music', trackCount: 4),
      );
      expect(await repository.all(), hasLength(1));
    });

    test('delete removes the folder and reports whether it existed', () async {
      await repository.save(music);

      expect(await repository.delete('Music'), isTrue);
      expect(await repository.byPath('Music'), isNull);
      expect(await repository.delete('Music'), isFalse);
    });
  });
}
