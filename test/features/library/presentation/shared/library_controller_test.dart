// WI-033 session 1: the shared Library controller (S-13, S-72) on the
// seeded library of WI-023 (240 fictional tracks, 4 playlists, 4 liked
// songs in the library): type chips per mode, each list in its order, the
// sort and grid choices (Studio only), pins and the long-press toggle,
// "Liked songs" in Playlists, and the empty library. WI-040 session 1:
// each mode's choices are kept in the settings store, across a restart.
import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_controller.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../settings/support.dart';
import '../../data/seeded_library.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late DateTime now;
  late DriftLibraryListings listings;
  late SettingsRepository store;

  ProviderContainer containerFor(
    AppDatabase database, {
    List<Override> overrides = const [],
    SettingsRepository? settings,
  }) {
    final created = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        libraryNowProvider.overrideWithValue(() => now),
        settingsRepositoryProvider.overrideWithValue(settings ?? store),
        ...overrides,
      ],
      // A failing list stays failed (no automatic retry in the tests).
      retry: (_, _) => null,
    );
    // Both modes' Library stay open, as a shown screen keeps its provider.
    for (final mode in AppMode.values) {
      created.listen(libraryContentProvider(mode), (_, _) {});
    }
    return created;
  }

  setUp(() async {
    db = await openSeededLibrary();
    now = DateTime.utc(2026, 12, 1, 10);
    store = await freshStore();
    container = containerFor(db);
    listings = DriftLibraryListings(db);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  LibraryController controller([ProviderContainer? from]) =>
      (from ?? container).read(libraryControllerProvider.notifier);

  /// [mode]'s Library once it has loaded and [where] holds: the lists are
  /// streams, so a change reaches the content a few events later.
  Future<LibraryContent> content(
    AppMode mode, {
    bool Function(LibraryContent)? where,
    ProviderContainer? from,
  }) async {
    final source = from ?? container;
    final provider = libraryContentProvider(mode);
    for (var i = 0; i < 500; i++) {
      final value = source.read(provider);
      if (value is AsyncError<LibraryContent>) {
        Error.throwWithStackTrace(value.error, value.stackTrace);
      }
      if (value is AsyncData<LibraryContent> &&
          (where == null || where(value.value))) {
        return value.value;
      }
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    fail('$mode Library never reached the expected content');
  }

  group('type chips', () {
    test('Simple: Playlists, Albums, Artists, Songs', () {
      expect(LibraryChip.inMode(AppMode.simple), [
        LibraryChip.playlists,
        LibraryChip.albums,
        LibraryChip.artists,
        LibraryChip.songs,
      ]);
    });

    test('Studio adds Folders, which opens a screen, not a list', () {
      expect(LibraryChip.inMode(AppMode.studio), [
        LibraryChip.playlists,
        LibraryChip.albums,
        LibraryChip.artists,
        LibraryChip.songs,
        LibraryChip.folders,
      ]);
      expect(LibraryChip.folders.list, isNull);
    });

    test('no Downloads or Downloaded chip in either mode (ADR-008)', () {
      expect(
        LibraryChip.values.map((chip) => chip.name),
        isNot(anyElement(contains('ownload'))),
      );
    });

    test('every list has its chip', () {
      for (final list in LibraryList.values) {
        expect(LibraryChip.of(list).list, list);
      }
    });
  });

  group('lists', () {
    test('opens on Playlists, most recent first, as a list', () async {
      for (final mode in AppMode.values) {
        expect(controller().choicesIn(mode), const LibraryChoices());
        final shown = await content(mode);
        expect(shown.list, LibraryList.playlists);
        expect(shown.sort, LibrarySort.recent);
        expect(shown.layout, LibraryLayout.list);
        expect(shown.libraryIsEmpty, isFalse);
        expect(shown.pinned, isEmpty);
        expect(
          shown.items,
          LibraryPlaylistItems(
            await listings.playlists(LibrarySort.recent).first,
            likedSongs: 4,
          ),
        );
      }
    });

    test('a chip shows its list in the default order', () async {
      controller().showList(AppMode.simple, LibraryList.albums);
      final albums = await content(
        AppMode.simple,
        where: (c) => c.list == LibraryList.albums,
      );
      expect(
        albums.items,
        LibraryAlbumItems(await listings.albums(LibrarySort.recent).first),
      );
      expect((albums.items as LibraryAlbumItems).albums, hasLength(24));

      controller().showList(AppMode.simple, LibraryList.artists);
      final artists = await content(
        AppMode.simple,
        where: (c) => c.list == LibraryList.artists,
      );
      expect(
        artists.items,
        LibraryArtistItems(await listings.artists(LibrarySort.recent).first),
      );
      expect((artists.items as LibraryArtistItems).artists, hasLength(8));

      controller().showList(AppMode.studio, LibraryList.songs);
      final songs = await content(
        AppMode.studio,
        where: (c) => c.list == LibraryList.songs,
      );
      expect(
        songs.items,
        LibrarySongItems(await listings.songs(LibrarySort.recent).first),
      );
      expect((songs.items as LibrarySongItems).songs, hasLength(240));
    });

    test('each mode keeps its own list', () async {
      controller().showList(AppMode.studio, LibraryList.artists);
      expect(
        (await content(
          AppMode.studio,
          where: (c) => c.list == LibraryList.artists,
        )).items,
        isA<LibraryArtistItems>(),
      );
      expect((await content(AppMode.simple)).list, LibraryList.playlists);

      controller().showList(AppMode.simple, LibraryList.songs);
      expect(
        (await content(
          AppMode.simple,
          where: (c) => c.list == LibraryList.songs,
        )).items,
        isA<LibrarySongItems>(),
      );
      expect(controller().choicesIn(AppMode.studio).list, LibraryList.artists);
    });

    test('a failing list fails the Library with its error', () async {
      final failing = containerFor(
        db,
        overrides: [
          pinnedItemsProvider.overrideWith(
            (ref) => Stream.error(StateError('pins unreadable')),
          ),
        ],
      );
      addTearDown(failing.dispose);
      await expectLater(
        content(AppMode.studio, from: failing),
        throwsA(isA<StateError>()),
      );
    });

    test('a new playlist shows without reopening the Library', () async {
      await content(AppMode.studio);
      await db
          .into(db.playlists)
          .insert(
            PlaylistsCompanion.insert(
              name: 'Aardvark songs',
              createdAt: now,
              updatedAt: now,
            ),
          );
      final shown = await content(
        AppMode.studio,
        where: (c) => (c.items as LibraryPlaylistItems).playlists.length == 5,
      );
      expect(
        (shown.items as LibraryPlaylistItems).playlists.first.playlist.name,
        'Aardvark songs',
      );
    });
  });

  group('sort (Studio)', () {
    test('orders the shown list; the other lists keep theirs', () async {
      controller()
        ..showList(AppMode.studio, LibraryList.albums)
        ..sortBy(AppMode.studio, LibrarySort.alphabetical);
      final albums = await content(
        AppMode.studio,
        where: (c) =>
            c.list == LibraryList.albums && c.sort == LibrarySort.alphabetical,
      );
      expect(
        albums.items,
        LibraryAlbumItems(
          await listings.albums(LibrarySort.alphabetical).first,
        ),
      );

      controller().showList(AppMode.studio, LibraryList.songs);
      final songs = await content(
        AppMode.studio,
        where: (c) => c.list == LibraryList.songs,
      );
      expect(songs.sort, LibrarySort.recent);

      controller().showList(AppMode.studio, LibraryList.albums);
      expect(
        (await content(
          AppMode.studio,
          where: (c) => c.list == LibraryList.albums,
        )).sort,
        LibrarySort.alphabetical,
      );
    });

    test('every order a list offers, in that order', () async {
      for (final list in LibraryList.values) {
        controller().showList(AppMode.studio, list);
        for (final sort in list.sorts) {
          controller().sortBy(AppMode.studio, sort);
          final shown = await content(
            AppMode.studio,
            where: (c) => c.list == list && c.sort == sort,
          );
          final expected = switch (list) {
            LibraryList.playlists => LibraryPlaylistItems(
              await listings.playlists(sort).first,
              likedSongs: 4,
            ),
            LibraryList.albums => LibraryAlbumItems(
              await listings.albums(sort).first,
            ),
            LibraryList.artists => LibraryArtistItems(
              await listings.artists(sort).first,
            ),
            LibraryList.songs => LibrarySongItems(
              await listings.songs(sort).first,
            ),
          };
          expect(shown.items, expected, reason: '$list by $sort');
        }
      }
    });

    test('an order the list does not offer is refused, nothing changes', () {
      controller().showList(AppMode.studio, LibraryList.artists);
      final before = controller().choicesIn(AppMode.studio);
      expect(
        () => controller().sortBy(AppMode.studio, LibrarySort.artist),
        throwsArgumentError,
      );
      expect(controller().choicesIn(AppMode.studio), before);
    });

    test('Simple keeps the default order and the list layout', () async {
      for (final mode in AppMode.values) {
        controller()
          ..showList(mode, LibraryList.songs)
          ..sortBy(mode, LibrarySort.alphabetical)
          ..setLayout(mode, LibraryLayout.grid);
      }
      final studio = await content(
        AppMode.studio,
        where: (c) => c.list == LibraryList.songs,
      );
      expect(studio.sort, LibrarySort.alphabetical);
      expect(studio.layout, LibraryLayout.grid);

      final simple = await content(
        AppMode.simple,
        where: (c) => c.list == LibraryList.songs,
      );
      expect(simple.sort, LibrarySort.recent);
      expect(simple.layout, LibraryLayout.list);
      expect(
        simple.items,
        LibrarySongItems(await listings.songs(LibrarySort.recent).first),
      );
      // Studio's choice stays for the sort sheet.
      expect(
        controller().choicesIn(AppMode.studio).sortOf(LibraryList.songs),
        LibrarySort.alphabetical,
      );
    });
  });

  group('grid toggle (Studio)', () {
    test('switches between list and grid for every list', () async {
      controller().toggleLayout(AppMode.studio);
      expect(
        (await content(
          AppMode.studio,
          where: (c) => c.layout == LibraryLayout.grid,
        )).list,
        LibraryList.playlists,
      );
      controller().showList(AppMode.studio, LibraryList.albums);
      expect(
        (await content(
          AppMode.studio,
          where: (c) => c.list == LibraryList.albums,
        )).layout,
        LibraryLayout.grid,
      );
      controller().toggleLayout(AppMode.studio);
      expect(
        (await content(
          AppMode.studio,
          where: (c) => c.layout == LibraryLayout.list,
        )).list,
        LibraryList.albums,
      );
    });

    test('the choices stay while the Library is closed', () async {
      final fresh = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          libraryNowProvider.overrideWithValue(() => now),
          settingsRepositoryProvider.overrideWithValue(store),
        ],
      );
      addTearDown(fresh.dispose);
      controller(fresh)
        ..showList(AppMode.studio, LibraryList.albums)
        ..sortBy(AppMode.studio, LibrarySort.artist)
        ..toggleLayout(AppMode.studio);
      // Open the Library, close it (its content is disposed), open again.
      final first = fresh.listen(
        libraryContentProvider(AppMode.studio),
        (_, _) {},
      );
      await content(AppMode.studio, from: fresh);
      first.close();
      await Future<void>.delayed(Duration.zero);
      final again = fresh.listen(
        libraryContentProvider(AppMode.studio),
        (_, _) {},
      );
      addTearDown(again.close);
      final shown = await content(AppMode.studio, from: fresh);
      expect(shown.list, LibraryList.albums);
      expect(shown.sort, LibrarySort.artist);
      expect(shown.layout, LibraryLayout.grid);
    });
  });

  group('kept across a restart (WI-040)', () {
    test('each mode opens on the list, orders and layout it was left '
        'with', () async {
      controller()
        ..showList(AppMode.studio, LibraryList.albums)
        ..sortBy(AppMode.studio, LibrarySort.artist)
        ..showList(AppMode.studio, LibraryList.songs)
        ..sortBy(AppMode.studio, LibrarySort.alphabetical)
        ..toggleLayout(AppMode.studio)
        ..showList(AppMode.simple, LibraryList.artists);
      await pumpEventQueue(); // the writes reach the device store
      container.dispose();

      final restarted = containerFor(db, settings: await restartApp());
      container = restarted; // disposed by tearDown
      final studio = await content(AppMode.studio);
      expect(studio.list, LibraryList.songs);
      expect(studio.sort, LibrarySort.alphabetical);
      expect(studio.layout, LibraryLayout.grid);
      expect(
        studio.items,
        LibrarySongItems(await listings.songs(LibrarySort.alphabetical).first),
      );
      expect(
        controller().choicesIn(AppMode.studio).sortOf(LibraryList.albums),
        LibrarySort.artist,
      );
      final simple = await content(AppMode.simple);
      expect(simple.list, LibraryList.artists);
      expect(simple.sort, LibrarySort.recent);
      expect(simple.layout, LibraryLayout.list);
    });

    test('a write the phone refuses keeps the choice while the app '
        'runs', () async {
      final refusing = containerFor(
        db,
        settings: SharedPreferencesSettingsRepository(
          RefusingPreferences(const {}),
        ),
      );
      addTearDown(refusing.dispose);
      controller(refusing)
        ..showList(AppMode.studio, LibraryList.albums)
        ..toggleLayout(AppMode.studio);
      await pumpEventQueue();
      final shown = await content(
        AppMode.studio,
        from: refusing,
        where: (c) => c.list == LibraryList.albums,
      );
      expect(shown.layout, LibraryLayout.grid);
    });
  });

  group('pins', () {
    test('a long-press pins, the next one unpins', () async {
      final target = AlbumPin(seedAlbumId(3));
      expect(await controller().togglePin(target), isTrue);
      final pinned = await content(
        AppMode.simple,
        where: (c) => c.pinned.isNotEmpty,
      );
      expect(pinned.isPinned(target), isTrue);
      expect(pinned.pinned.single, isA<PinnedAlbum>());
      expect((pinned.pinned.single as PinnedAlbum).album.title, seedAlbums[3]);
      final stored = await db.select(db.pins).getSingle();
      expect(stored.pinnedAt, now);

      expect(await controller().togglePin(target), isFalse);
      final unpinned = await content(
        AppMode.simple,
        where: (c) => c.pinned.isEmpty,
      );
      expect(unpinned.isPinned(target), isFalse);
    });

    test('two quick long-presses pin and unpin', () async {
      const target = PlaylistPin(1);
      expect(await controller().togglePin(target), isTrue);
      expect(await controller().togglePin(target), isFalse);
      expect(await db.select(db.pins).get(), isEmpty);
    });

    test('the Pinned row lists the oldest pin first', () async {
      await controller().pin(ArtistPin(seedArtistId(2)));
      now = now.add(const Duration(minutes: 1));
      await controller().pin(const PlaylistPin(2));
      now = now.add(const Duration(minutes: 1));
      await controller().pin(AlbumPin(seedAlbumId(0)));
      // Pinning again keeps its place.
      now = now.add(const Duration(minutes: 1));
      await controller().pin(ArtistPin(seedArtistId(2)));

      final shown = await content(
        AppMode.studio,
        where: (c) => c.pinned.length == 3,
      );
      expect(shown.pinned.map((item) => item.target), [
        ArtistPin(seedArtistId(2)),
        const PlaylistPin(2),
        AlbumPin(seedAlbumId(0)),
      ]);
      expect(await controller().unpin(const PlaylistPin(2)), isTrue);
      expect(await controller().unpin(const PlaylistPin(2)), isFalse);
    });

    test('Liked songs leads Playlists only while it is not pinned', () async {
      final before = await content(AppMode.simple);
      expect((before.items as LibraryPlaylistItems).likedSongs, 4);

      await controller().togglePin(const LikedSongsPin());
      final pinned = await content(
        AppMode.simple,
        where: (c) => c.pinned.isNotEmpty,
      );
      expect(pinned.pinned, [const PinnedLikedSongs(trackCount: 4)]);
      expect((pinned.items as LibraryPlaylistItems).likedSongs, isNull);
      expect(
        (pinned.items as LibraryPlaylistItems).playlists,
        hasLength(seedPlaylists.length),
      );
    });

    test('the pins follow a mode switch', () async {
      await controller().pin(const LikedSongsPin());
      for (final mode in AppMode.values) {
        expect(
          (await content(
            mode,
            where: (c) => c.pinned.isNotEmpty,
          )).isPinned(const LikedSongsPin()),
          isTrue,
        );
      }
    });
  });

  group('empty library (S-72)', () {
    late AppDatabase empty;
    late ProviderContainer emptyContainer;

    setUp(() {
      empty = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
      emptyContainer = containerFor(empty);
    });

    tearDown(() async {
      emptyContainer.dispose();
      await empty.close();
    });

    test('no songs and no playlists: empty, in both modes', () async {
      for (final mode in AppMode.values) {
        final shown = await content(mode, from: emptyContainer);
        expect(shown.libraryIsEmpty, isTrue);
        expect(shown.pinned, isEmpty);
        expect(shown.items, const LibraryPlaylistItems([], likedSongs: 0));
      }
    });

    test('a playlist alone is not empty', () async {
      await empty
          .into(empty.playlists)
          .insert(
            PlaylistsCompanion.insert(
              name: 'For later',
              createdAt: now,
              updatedAt: now,
            ),
          );
      expect(
        (await content(
          AppMode.studio,
          from: emptyContainer,
          where: (c) => !c.libraryIsEmpty,
        )).libraryIsEmpty,
        isFalse,
      );
    });

    test('fills while a scan writes the first songs', () async {
      emptyContainer
          .read(libraryControllerProvider.notifier)
          .showList(AppMode.simple, LibraryList.albums);
      expect(
        (await content(
          AppMode.simple,
          from: emptyContainer,
          where: (c) => c.list == LibraryList.albums,
        )).libraryIsEmpty,
        isTrue,
      );
      final rows = [
        for (final track in seedTracks.take(10)) trackRowFor(track),
      ];
      final collections = LibraryCollections.of(rows);
      await empty.batch((batch) {
        batch.insertAll(empty.tracks, rows);
        batch.insertAll(empty.albums, collections.albums.values);
        batch.insertAll(empty.artists, collections.artists.values);
      });
      final shown = await content(
        AppMode.simple,
        from: emptyContainer,
        where: (c) => !c.libraryIsEmpty && !c.items.isEmpty,
      );
      expect(
        (shown.items as LibraryAlbumItems).albums.single.title,
        seedAlbums[0],
      );
    });
  });
}
