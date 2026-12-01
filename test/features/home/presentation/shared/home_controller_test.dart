// WI-030: the shared Home controller (S-10) on the seeded library of
// WI-023 (240 fictional tracks with plays, likes and playlists): the
// greeting, "Jump back in", the "Recently added" shelf, "Recently played",
// the empty library, refreshes after plays and scans, and playing a row.
// The audio handler runs on the fake engine. WI-055 (AC2): plays that
// record where they were started from; the seed's plays record none (old
// history), so WI-030's expectations stay as they were.
import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/history/data/history_providers.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_content.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_controller.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/data/queue_providers.dart';

import '../../../library/data/seeded_library.dart';
import '../../../player/support/fake_audio_focus.dart';
import '../../../player/support/fake_playback_clock.dart';
import '../../../player/support/fake_playback_engine.dart';
import '../../../player/support/fake_source_availability.dart';
import '../../../player/support/fake_timers.dart';

void main() {
  late AppDatabase db;
  late FakePlaybackEngine engine;
  late OffbeatAudioHandler handler;
  late FakeTimers timers;
  late DateTime clockStart;
  late ProviderContainer container;
  late Map<MediaId, Album> seededAlbums;

  ProviderContainer containerFor(
    AppDatabase database, {
    List<Override> overrides = const [],
  }) => ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      audioHandlerProvider.overrideWithValue(handler),
      albumArtworkFinderProvider.overrideWithValue((_) async => null),
      homeClockProvider.overrideWithValue(
        HomeClock(now: () => clockStart.add(timers.now), timer: timers.start),
      ),
      ...overrides,
    ],
    // A failing list stays failed (no automatic retry in the tests).
    retry: (_, _) => null,
  );

  setUp(() async {
    db = await openSeededLibrary();
    engine = FakePlaybackEngine();
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    timers = FakeTimers();
    clockStart = DateTime(2026, 12, 1, 11, 30);
    container = containerFor(db);
    seededAlbums = {
      for (final a in await DriftLibraryListings(
        db,
      ).albums(LibrarySort.alphabetical).first)
        a.id: a,
    };
  });

  tearDown(() async {
    container.dispose();
    if (!engine.disposed) await handler.dispose();
    await db.close();
  });

  /// Home's content in [from], kept alive by a listener as a screen keeps
  /// it (an auto-dispose provider only read is disposed while loading).
  Future<HomeContent> loadHome(ProviderContainer from) {
    final sub = from.listen(homeControllerProvider, (_, _) {});
    addTearDown(sub.close);
    return from.read(homeControllerProvider.future);
  }

  /// Album [k] of the seed as the library lists it.
  Album album(int k) => seededAlbums[seedAlbumId(k)]!;
  DateTime at(int minutes) => seedPlaysStart.add(Duration(minutes: minutes));
  List<MediaId> ids(List<Track> tracks) => [for (final t in tracks) t.id];

  /// Keeps Home alive and returns its content once it has [matching].
  Future<HomeContent> homeWhere(
    bool Function(HomeContent content) matching,
  ) async {
    final found = Completer<HomeContent>();
    final sub = container.listen(homeControllerProvider, (_, next) {
      final value = next.value;
      if (value != null && matching(value) && !found.isCompleted) {
        found.complete(value);
      }
    }, fireImmediately: true);
    try {
      return await found.future.timeout(const Duration(seconds: 5));
    } finally {
      sub.close();
    }
  }

  group('content on the seeded library', () {
    late HomeContent home;

    setUp(() async {
      home = await loadHome(container);
    });

    test('jump back in: the albums played last, "Liked songs" among them by '
        'when a liked track was last played', () {
      // Liked tracks: only 0/0 was played (minute 100), between album 0
      // (last play 200, track 0/1) and album 20 (10).
      expect(home.jumpBackIn, [
        HomeAlbumTile(album(3), at(500)),
        HomeAlbumTile(album(12), at(400)),
        HomeAlbumTile(album(6), at(300)),
        HomeAlbumTile(album(0), at(200)),
        HomeLikedSongsTile(at(100)),
        HomeAlbumTile(album(20), at(10)),
      ]);
      expect(home.jumpBackIn, hasLength(HomeLimits.jumpBackIn));
      final first = home.jumpBackIn.first as HomeAlbumTile;
      expect(first.album.title, seedAlbums[3]);
      expect(first.album.artist, seedArtists[1]);
    });

    test('recently added: the ten albums with the newest tracks', () {
      expect(home.recentlyAdded, hasLength(HomeLimits.recentlyAdded));
      expect(
        [for (final a in home.recentlyAdded) a.id],
        [for (var k = 23; k >= 14; k--) seedAlbumId(k)],
      );
      expect(home.recentlyAdded.first.title, 'Lantern Field');
    });

    test('recently played: the five tracks played last, each once', () {
      expect(ids(home.recentlyPlayed), [
        seedTrackId(3, 2),
        seedTrackId(12, 9),
        seedTrackId(6, 4),
        seedTrackId(0, 1),
        seedTrackId(0, 0),
      ]);
      expect(home.recentlyPlayed.first.title, seedTrack(3, 2).title);
    });

    test('the library is not empty', () {
      expect(home.libraryIsEmpty, isFalse);
    });
  });

  group('refreshes', () {
    test('a counted play moves its album and track to the top', () async {
      await loadHome(container);

      final played = homeWhere(
        (home) => home.recentlyPlayed.first.id == seedTrackId(20, 4),
      );
      await container
          .read(playEventRepositoryProvider)
          .record(
            trackId: seedTrackId(20, 4),
            playedAt: at(900),
            listened: const Duration(minutes: 1),
          );
      final home = await played;

      expect(home.jumpBackIn.first, HomeAlbumTile(album(20), at(900)));
      // Album 20 leaves its old place; the rest keep their order.
      expect(
        [for (final t in home.jumpBackIn.skip(1)) t.lastPlayed],
        [at(500), at(400), at(300), at(200), at(100)],
      );
      expect(home.recentlyPlayed, hasLength(HomeLimits.recentlyPlayed));
    });

    test('a liked track played: its album first, "Liked songs" right after '
        'it', () async {
      await loadHome(container);

      final played = homeWhere(
        (home) => home.jumpBackIn.first.lastPlayed == at(900),
      );
      await container
          .read(playEventRepositoryProvider)
          .record(
            trackId: seedTrackId(9, 1), // liked
            playedAt: at(900),
            listened: const Duration(minutes: 1),
          );
      final home = await played;

      expect(home.jumpBackIn.take(2), [
        HomeAlbumTile(album(9), at(900)),
        HomeLikedSongsTile(at(900)),
      ]);
      expect(home.jumpBackIn, hasLength(HomeLimits.jumpBackIn));
    });

    test('no likes left: "Liked songs" leaves Jump back in', () async {
      await loadHome(container);

      final unliked = homeWhere(
        (home) => home.jumpBackIn.whereType<HomeLikedSongsTile>().isEmpty,
      );
      await db.delete(db.likes).go();
      final home = await unliked;

      expect(home.jumpBackIn, hasLength(5));
      expect(home.jumpBackIn, everyElement(isA<HomeAlbumTile>()));
    });
  });

  group('where plays started (WI-055, AC2)', () {
    Future<int> playlistId(String name) async => (await (db.select(
      db.playlists,
    )..where((p) => p.name.equals(name))).getSingle()).id;

    /// A counted play of [track] at [minutes], started from [source].
    Future<void> record(MediaId track, int minutes, PlaySource source) =>
        container
            .read(playEventRepositoryProvider)
            .record(
              trackId: track,
              playedAt: at(minutes),
              listened: const Duration(minutes: 1),
              source: source,
            );

    List<String> labels(HomeContent home) => [
      for (final tile in home.jumpBackIn)
        switch (tile) {
          HomeAlbumTile(:final album) => 'album ${album.title}',
          HomePlaylistTile(:final playlist) =>
            'playlist ${playlist.playlist.name}',
          HomeLikedSongsTile() => 'Liked songs',
        },
    ];

    test('a play started from a playlist appears as that playlist, not as '
        'its track\'s album', () async {
      final monday = await playlistId('Monday, gently');
      await loadHome(container);
      final played = homeWhere((h) => h.jumpBackIn.first.lastPlayed == at(900));
      // 9/1 is liked: started from a playlist, it moves neither its album
      // nor "Liked songs".
      await record(seedTrackId(9, 1), 900, PlaylistPlaySource(monday));
      final home = await played;

      final tile = home.jumpBackIn.first as HomePlaylistTile;
      expect(tile.playlist.playlist.id, monday);
      expect(tile.playlist.trackCount, 4);
      expect(tile.lastPlayed, at(900));
      expect(labels(home), [
        'playlist Monday, gently',
        'album ${seedAlbums[3]}',
        'album ${seedAlbums[12]}',
        'album ${seedAlbums[6]}',
        'album ${seedAlbums[0]}',
        'Liked songs',
      ]);
      expect(home.jumpBackIn[5], HomeLikedSongsTile(at(100)));
    });

    test(
      'a play started from Liked songs appears as Liked songs, once',
      () async {
        await loadHome(container);
        final played = homeWhere(
          (h) => h.jumpBackIn.first.lastPlayed == at(900),
        );
        await record(seedTrackId(9, 1), 900, PlaySource.liked);
        final home = await played;

        expect(home.jumpBackIn, [
          HomeLikedSongsTile(at(900)),
          HomeAlbumTile(album(3), at(500)),
          HomeAlbumTile(album(12), at(400)),
          HomeAlbumTile(album(6), at(300)),
          HomeAlbumTile(album(0), at(200)),
          HomeAlbumTile(album(20), at(10)),
        ]);
      },
    );

    test('a play started from an album appears as the album, once', () async {
      await loadHome(container);
      final played = homeWhere((h) => h.jumpBackIn.first.lastPlayed == at(900));
      await record(seedTrackId(20, 4), 900, AlbumPlaySource(seedAlbumId(20)));
      final home = await played;

      expect(home.jumpBackIn, [
        HomeAlbumTile(album(20), at(900)),
        HomeAlbumTile(album(3), at(500)),
        HomeAlbumTile(album(12), at(400)),
        HomeAlbumTile(album(6), at(300)),
        HomeAlbumTile(album(0), at(200)),
        HomeLikedSongsTile(at(100)),
      ]);
    });

    test(
      'an artist is not a tile; its plays leave Jump back in as it was',
      () async {
        final before = await loadHome(container);
        await record(
          seedTrackId(7, 0),
          900,
          ArtistPlaySource(seedTrack(7, 0).artistId),
        );
        final after = await homeWhere(
          (h) => h.recentlyPlayed.first.id == seedTrackId(7, 0),
        );
        expect(after.jumpBackIn, before.jumpBackIn);
      },
    );

    test('a deleted playlist leaves Jump back in', () async {
      final monday = await playlistId('Monday, gently');
      await record(seedTrackId(0, 0), 900, PlaylistPlaySource(monday));
      final shown = await homeWhere(
        (h) => h.jumpBackIn.first is HomePlaylistTile,
      );
      expect(shown.jumpBackIn, hasLength(HomeLimits.jumpBackIn));

      final gone = homeWhere(
        (h) => h.jumpBackIn.whereType<HomePlaylistTile>().isEmpty,
      );
      await (db.delete(db.playlists)..where((p) => p.id.equals(monday))).go();
      final home = await gone;

      // As the seed alone shows it (old history).
      expect(home.jumpBackIn, [
        HomeAlbumTile(album(3), at(500)),
        HomeAlbumTile(album(12), at(400)),
        HomeAlbumTile(album(6), at(300)),
        HomeAlbumTile(album(0), at(200)),
        HomeLikedSongsTile(at(100)),
        HomeAlbumTile(album(20), at(10)),
      ]);
    });

    test('sources and old history together: one tile per album, at its '
        'newest play', () async {
      final drive = await playlistId('Long drive');
      await record(seedTrackId(12, 0), 450, AlbumPlaySource(seedAlbumId(12)));
      await record(seedTrackId(3, 0), 350, AlbumPlaySource(seedAlbumId(3)));
      await record(seedTrackId(0, 0), 250, PlaylistPlaySource(drive));
      final home = await homeWhere(
        (h) => h.jumpBackIn.any((t) => t is HomePlaylistTile),
      );

      expect(labels(home), [
        'album ${seedAlbums[3]}', // 500, old history beats its 350
        'album ${seedAlbums[12]}', // 450 from the album, beats its old 400
        'album ${seedAlbums[6]}', // 300
        'playlist Long drive', // 250
        'album ${seedAlbums[0]}', // 200
        'Liked songs', // 100
      ]);
      expect(home.jumpBackIn[1].lastPlayed, at(450));
    });

    test('through the player: a queue started from a playlist, played past '
        '30 s, shows the playlist first', () async {
      final monday = await playlistId('Monday, gently');
      final clock = FakePlaybackClock(at(1000));
      final playing = containerFor(
        db,
        overrides: [playbackClockProvider.overrideWithValue(clock.clock)],
      );
      addTearDown(playing.dispose);
      playing.read(playHistoryRecordingProvider);
      final sub = playing.listen(homeControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await playing.read(homeControllerProvider.future);

      await playing.read(queueControlsProvider).playTracks([
        seedTrack(4, 0),
        seedTrack(4, 1),
      ], source: PlaylistPlaySource(monday));
      await pumpEventQueue();
      engine.position += const Duration(seconds: 31);
      clock.elapse(const Duration(seconds: 31));
      await playing.read(playHistoryRecordingProvider).flush();

      final found = Completer<HomeContent>();
      final watch = playing.listen(homeControllerProvider, (_, next) {
        final value = next.value;
        if (value != null &&
            value.jumpBackIn.first is HomePlaylistTile &&
            !found.isCompleted) {
          found.complete(value);
        }
      }, fireImmediately: true);
      addTearDown(watch.close);
      final home = await found.future.timeout(const Duration(seconds: 5));

      expect(
        (home.jumpBackIn.first as HomePlaylistTile).playlist.playlist.id,
        monday,
      );
      expect(home.jumpBackIn.first.lastPlayed, at(1000));
      expect(
        home.jumpBackIn.whereType<HomeAlbumTile>().map((t) => t.album.id),
        isNot(contains(seedAlbumId(4))),
        reason: 'the play counts toward the playlist, not the album',
      );
    });

    test('a row of Recently played starts a queue from other', () async {
      final home = await loadHome(container);
      await handler.setQueue(const [], source: PlaySource.liked);
      final sub = container.listen(homeControllerProvider, (_, _) {});
      addTearDown(sub.close);

      await container
          .read(homeControllerProvider.notifier)
          .playRecentlyPlayed(home.recentlyPlayed[1]);
      expect(handler.queueSource, PlaySource.other);
    });
  });

  group('empty library', () {
    late AppDatabase empty;
    late ProviderContainer emptyContainer;

    setUp(() {
      empty = AppDatabase(NativeDatabase.memory());
      emptyContainer = containerFor(empty);
    });

    tearDown(() async {
      emptyContainer.dispose();
      await empty.close();
    });

    test('nothing to list: the library is empty', () async {
      final home = await loadHome(emptyContainer);

      expect(home.libraryIsEmpty, isTrue);
      expect(home.jumpBackIn, isEmpty);
      expect(home.recentlyAdded, isEmpty);
      expect(home.recentlyPlayed, isEmpty);
    });

    test('a scan fills it: Home fills too, nothing played yet', () async {
      await loadHome(emptyContainer);
      final filled = Completer<HomeContent>();
      final sub = emptyContainer.listen(homeControllerProvider, (_, next) {
        final value = next.value;
        if (value != null && !value.libraryIsEmpty && !filled.isCompleted) {
          filled.complete(value);
        }
      });
      addTearDown(sub.close);

      // What the scanner writes for one album.
      final rows = [for (var n = 0; n < 10; n++) trackRowFor(seedTrack(5, n))];
      final collections = LibraryCollections.of(rows);
      await empty.batch((batch) {
        batch.insertAll(empty.tracks, rows);
        batch.insertAll(empty.albums, collections.albums.values);
      });
      final home = await filled.future.timeout(const Duration(seconds: 5));

      expect([for (final a in home.recentlyAdded) a.id], [seedAlbumId(5)]);
      expect(home.jumpBackIn, isEmpty);
      expect(home.recentlyPlayed, isEmpty);
    });
  });

  test('a list that fails: Home fails with its error', () async {
    final failing = containerFor(
      db,
      overrides: [
        recentlyAddedAlbumsProvider(limit: HomeLimits.recentlyAdded)
            .overrideWith((ref) => Stream.error(StateError('disk gone'))),
      ],
    );
    addTearDown(failing.dispose);

    await expectLater(loadHome(failing), throwsA(isA<StateError>()));
  });

  group('playing a row of Recently played', () {
    test('the list as shown becomes the queue, from the tapped track; it '
        'plays', () async {
      final home = await loadHome(container);
      final sub = container.listen(homeControllerProvider, (_, _) {});
      addTearDown(sub.close);

      await container
          .read(homeControllerProvider.notifier)
          .playRecentlyPlayed(home.recentlyPlayed[2]);

      expect(
        [for (final item in handler.queue.value) item.id],
        [for (final t in home.recentlyPlayed) t.id.value],
      );
      expect(handler.playbackState.value.queueIndex, 2);
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.mediaItem.value?.id, seedTrackId(6, 4).value);
    });

    test('a track no longer in the list plays on its own', () async {
      await loadHome(container);
      final sub = container.listen(homeControllerProvider, (_, _) {});
      addTearDown(sub.close);

      await container
          .read(homeControllerProvider.notifier)
          .playRecentlyPlayed(seedTrack(15, 3));

      expect(
        [for (final item in handler.queue.value) item.id],
        [seedTrackId(15, 3).value],
      );
      expect(handler.playbackState.value.playing, isTrue);
    });
  });

  group('greeting', () {
    test('by the time of day', () {
      final sub = container.listen(homeGreetingProvider, (_, _) {});
      addTearDown(sub.close);

      expect(sub.read(), HomeGreeting.morning); // 11:30
    });

    test('changes by itself at the boundary, then waits for the next '
        'one', () async {
      final seen = <HomeGreeting>[];
      final sub = container.listen(
        homeGreetingProvider,
        (_, next) => seen.add(next),
        fireImmediately: true,
      );
      addTearDown(sub.close);

      await timers.elapse(const Duration(minutes: 29)); // 11:59
      expect(seen, [HomeGreeting.morning]);

      await timers.elapse(const Duration(minutes: 1)); // 12:00
      expect(seen, [HomeGreeting.morning, HomeGreeting.afternoon]);

      await timers.elapse(const Duration(hours: 5)); // 17:00
      expect(seen, [
        HomeGreeting.morning,
        HomeGreeting.afternoon,
        HomeGreeting.evening,
      ]);
      expect(timers.active, 1); // waiting for 05:00
    });

    test('no timer left once Home is gone', () async {
      final sub = container.listen(homeGreetingProvider, (_, _) {});
      expect(timers.active, 1);

      sub.close();
      await timers.elapse(Duration.zero);

      expect(timers.active, 0);
    });
  });
}
