// Every listing provider of WI-023 on the seeded library of 240 tracks
// (AC1). The queries' orders are tested in detail next to their drift
// implementations; here each provider is read through a ProviderContainer
// with the database overridden, as screens will read it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/domain/folder_tree.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';

import 'seeded_library.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await openSeededLibrary();
    container = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() => db.close());

  // The provider's first value, kept alive while it is read.
  Future<T> read<T>(ProviderListenable<AsyncValue<T>> provider) async {
    final subscription = container.listen(provider, (_, _) {});
    try {
      for (;;) {
        final value = container.read(provider);
        if (value is AsyncData<T>) return value.value;
        if (value is AsyncError<T>) {
          Error.throwWithStackTrace(value.error, value.stackTrace);
        }
        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      subscription.close();
    }
  }

  test('the seed has at least 200 tracks', () async {
    expect(seedTracks.length, greaterThanOrEqualTo(200));
    expect(await db.select(db.tracks).get(), hasLength(seedTracks.length));
  });

  test('the database provider must be overridden', () {
    final bare = ProviderContainer.test();
    expect(() => bare.read(appDatabaseProvider), throwsA(anything));
  });

  group('Library lists, in every offered order', () {
    for (final sort in LibraryList.songs.sorts) {
      test('librarySongs($sort)', () async {
        final songs = await read(librarySongsProvider(sort));
        expect(songs, hasLength(240));
        expect(songs.first.id, switch (sort) {
          LibrarySort.recent => seedTrackId(3, 2),
          LibrarySort.alphabetical => seedTrackId(10, 9),
          LibrarySort.artist => seedTrackId(7, 0),
          LibrarySort.dateAdded => seedTrackId(23, 9),
        });
      });
    }

    for (final sort in LibraryList.albums.sorts) {
      test('libraryAlbums($sort)', () async {
        final albums = await read(libraryAlbumsProvider(sort));
        expect(albums, hasLength(24));
        expect(albums.first.id, switch (sort) {
          LibrarySort.recent => seedAlbumId(3),
          LibrarySort.alphabetical => seedAlbumId(17),
          LibrarySort.artist => seedAlbumId(7),
          LibrarySort.dateAdded => seedAlbumId(23),
        });
      });
    }

    for (final sort in LibraryList.artists.sorts) {
      test('libraryArtists($sort)', () async {
        final artists = await read(libraryArtistsProvider(sort));
        expect(artists, hasLength(8));
        expect(artists.first.id, switch (sort) {
          LibrarySort.recent => seedArtistId(2),
          LibrarySort.alphabetical => seedArtistId(3),
          LibrarySort.dateAdded => seedArtistId(8),
          LibrarySort.artist => throw StateError('not offered'),
        });
      });
    }

    for (final sort in LibraryList.playlists.sorts) {
      test('libraryPlaylists($sort)', () async {
        final playlists = await read(libraryPlaylistsProvider(sort));
        expect(playlists, hasLength(4));
        expect(playlists.first.playlist.name, 'Late shift');
      });
    }

    test('an order a list does not offer is an error', () async {
      await expectLater(
        read(libraryArtistsProvider(LibrarySort.artist)),
        throwsArgumentError,
      );
    });
  });

  test('libraryGenres', () async {
    final genres = await read(libraryGenresProvider);
    expect(
      [for (final g in genres) g.name],
      ['Ambient', 'Folk', 'Indie', 'Jazz'],
    );
  });

  test('recentlyAdded', () async {
    final tracks = await read(recentlyAddedProvider(limit: 3));
    expect(
      [for (final t in tracks) t.id],
      [for (var n = 9; n >= 7; n--) seedTrackId(23, n)],
    );
    expect(await read(recentlyAddedProvider()), hasLength(20));
  });

  group('album', () {
    test('album and albumTracks', () async {
      expect((await read(albumProvider(seedAlbumId(3))))?.title, seedAlbums[3]);
      final tracks = await read(albumTracksProvider(seedAlbumId(3)));
      expect(
        [for (final t in tracks) t.id],
        [for (var n = 0; n < 10; n++) seedTrackId(3, n)],
      );
    });
  });

  group('artist', () {
    test('artist, artistAlbums, artistPopularTracks, artistTracks', () async {
      final id = seedArtistId(1);
      expect((await read(artistProvider(id)))?.name, 'Mira Solanke');
      expect(
        [for (final a in await read(artistAlbumsProvider(id))) a.id],
        [seedAlbumId(2), seedAlbumId(1), seedAlbumId(0)],
      );
      final popular = await read(artistPopularTracksProvider(id, limit: 2));
      expect(
        [for (final t in popular) t.id],
        [seedTrackId(0, 0), seedTrackId(0, 1)],
      );
      expect(await read(artistPopularTracksProvider(id)), hasLength(5));
      expect(await read(artistTracksProvider(id)), hasLength(30));
    });
  });

  group('genre', () {
    test(
      'genreTracks, genrePopularTracks, genreNewAlbums, genreArtists',
      () async {
        expect(await read(genreTracksProvider('Jazz')), hasLength(60));
        final popular = await read(
          genrePopularTracksProvider('Indie', limit: 1),
        );
        expect([for (final t in popular) t.id], [seedTrackId(0, 0)]);
        final albums = await read(genreNewAlbumsProvider('Jazz'));
        expect(
          [for (final a in albums) a.id],
          [
            for (final k in [21, 17, 13, 9, 5, 1]) seedAlbumId(k),
          ],
        );
        final artists = await read(genreArtistsProvider('Folk'));
        expect(artists, hasLength(5));
      },
    );
  });

  group('folders', () {
    test('folderRoots and folderContents', () async {
      final roots = await read(folderRootsProvider);
      expect(
        [for (final r in roots) r.volume.kind],
        [StorageKind.internal, StorageKind.removable],
      );
      final demos = await read(folderContentsProvider('$seedCard/Music/Demos'));
      expect(demos?.tracks, hasLength(5));
      expect(await read(folderContentsProvider('$seedCard/Nope')), isNull);
    });
  });

  group('pins', () {
    test('pinnedItems and isPinned follow the pin repository', () async {
      expect(await read(pinnedItemsProvider), isEmpty);
      expect(await read(isPinnedProvider(const LikedSongsPin())), isFalse);

      await container
          .read(pinRepositoryProvider)
          .pin(const LikedSongsPin(), at: seedPlaysStart);

      final items = await read(pinnedItemsProvider);
      expect(items, [const PinnedLikedSongs(trackCount: 4)]);
      expect(await read(isPinnedProvider(const LikedSongsPin())), isTrue);
    });
  });
}
