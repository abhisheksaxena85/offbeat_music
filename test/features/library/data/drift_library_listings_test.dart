// Library lists and their orders on the seeded library (WI-023, AC1).
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/stored_date_time.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/data/library_query_support.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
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

  // WI-030: what Home (S-10) lists.

  /// Records a play of [trackId] [minutes] after the seed's plays started.
  Future<void> play(String trackId, int minutes) => db
      .into(db.playEvents)
      .insert(
        PlayEventsCompanion.insert(
          trackId: trackId,
          playedAt: seedPlaysStart.add(Duration(minutes: minutes)),
          listenedMs: 60000,
        ),
      );

  group('recently added albums', () {
    test('the albums with the newest tracks, newest first', () async {
      final albums = await listings.recentlyAddedAlbums(limit: 5).first;

      expect(
        [for (final a in albums) a.id],
        [for (var k = 23; k >= 19; k--) seedAlbumId(k)],
      );
    });

    test('albums added at the same time: A–Z by title, also at the '
        'limit', () async {
      // Glass Elevator (4), Small Hours (15) and Lantern Field (23) added
      // together, after everything else: by id the limit would keep 4, 15.
      await (db.update(db.tracks)..where(
            (t) => t.albumId.isIn([
              seedAlbumId(4).value,
              seedAlbumId(15).value,
              seedAlbumId(23).value,
            ]),
          ))
          .write(TracksCompanion(dateAdded: Value(DateTime.utc(2027))));

      final albums = await listings.recentlyAddedAlbums(limit: 2).first;

      expect(
        [for (final a in albums) a.title],
        ['Glass Elevator', 'Lantern Field'],
      );
    });

    test('nothing in the library: empty', () async {
      await db.delete(db.albums).go();
      await db.delete(db.tracks).go();

      expect(await listings.recentlyAddedAlbums().first, isEmpty);
    });

    test('a limit below 1 is refused', () {
      expect(() => listings.recentlyAddedAlbums(limit: 0), throwsArgumentError);
    });
  });

  // WI-045: History (S-26).
  group('play history', () {
    test('every play, newest first, a track once per play', () async {
      final plays = await listings.playHistory().first;

      // 5 + 3 + 4 + 1 + 2 + 1 + 3 seeded plays.
      expect(plays, hasLength(19));
      expect(plays.first.track.id, seedTrackId(3, 2));
      expect(
        plays.first.playedAt,
        seedPlaysStart.add(const Duration(minutes: 500)),
      );
      final times = [for (final p in plays) p.playedAt];
      expect(times, orderedEquals([...times]..sort((a, b) => b.compareTo(a))));
      expect(plays.where((p) => p.track.id == seedTrackId(0, 0)), hasLength(5));
      expect({for (final p in plays) p.playId}, hasLength(19));
    });

    test('kept to the limit; tag edits applied; a track gone from the '
        'library left out', () async {
      await play(seedTrackId(10, 9).value, 600);
      await play('ms:99999', 700);

      final plays = await listings.playHistory(limit: 2).first;

      expect(
        [for (final p in plays) p.track.id],
        [seedTrackId(10, 9), seedTrackId(3, 2)],
      );
      expect(plays.first.track.title, seedOverrideTitle);
    });

    test('a new play shows at once; clearing empties it', () async {
      final emitted = listings.playHistory(limit: 3).take(3).toList();
      await pumpEventQueue();
      await play(seedTrackId(20, 0).value, 900);
      await pumpEventQueue();
      await db.delete(db.playEvents).go();

      final lists = await emitted;
      expect(lists[1].first.track.id, seedTrackId(20, 0));
      expect(lists.last, isEmpty);
    });

    test('a limit below 1 is refused', () {
      expect(() => listings.playHistory(limit: 0), throwsArgumentError);
    });
  });

  group('recently played', () {
    test('tracks by their last play, newest first, each once', () async {
      final tracks = await listings.recentlyPlayed(limit: 10).first;

      // Every played track (7), never-played ones left out.
      expect(ids(tracks), [
        seedTrackId(3, 2),
        seedTrackId(12, 9),
        seedTrackId(6, 4),
        seedTrackId(0, 1),
        seedTrackId(0, 0),
        seedTrackId(6, 5),
        seedTrackId(20, 0),
      ]);
    });

    test('kept to the limit', () async {
      final tracks = await listings.recentlyPlayed(limit: 2).first;

      expect(ids(tracks), [seedTrackId(3, 2), seedTrackId(12, 9)]);
    });

    test('tag edits applied; a track gone from the library left out, '
        'also at the limit', () async {
      await play(seedTrackId(10, 9).value, 600);
      await play('ms:99999', 700);

      final tracks = await listings.recentlyPlayed(limit: 2).first;

      expect(ids(tracks), [seedTrackId(10, 9), seedTrackId(3, 2)]);
      expect(tracks.first.title, seedOverrideTitle);
    });

    test('a new play moves its track to the top', () async {
      final emitted = listings.recentlyPlayed(limit: 3).take(2).toList();
      await pumpEventQueue();
      await play(seedTrackId(20, 0).value, 900);

      final lists = await emitted;
      expect(ids(lists.last), [
        seedTrackId(20, 0),
        seedTrackId(3, 2),
        seedTrackId(12, 9),
      ]);
    });

    test('nothing played: empty', () async {
      await db.delete(db.playEvents).go();

      expect(await listings.recentlyPlayed().first, isEmpty);
    });

    test('a limit below 1 is refused', () {
      expect(() => listings.recentlyPlayed(limit: 0), throwsArgumentError);
    });
  });

  group('recently played albums', () {
    test('albums by the last play of any of their tracks, with its '
        'time', () async {
      final albums = await listings.recentlyPlayedAlbums().first;

      DateTime at(int minutes) =>
          seedPlaysStart.add(Duration(minutes: minutes));
      expect(albums, hasLength(5));
      expect(
        [for (final a in albums) (a.album.id, a.lastPlayed)],
        [
          (seedAlbumId(3), at(500)),
          (seedAlbumId(12), at(400)),
          (seedAlbumId(6), at(300)),
          (seedAlbumId(0), at(200)),
          (seedAlbumId(20), at(10)),
        ],
      );
      expect(albums.first.album.title, seedAlbums[3]);
      expect(albums.first.album.trackCount, 10);
    });

    test('kept to the limit; plays of tracks gone from the library do not '
        'count', () async {
      await play('ms:99999', 900);

      final albums = await listings.recentlyPlayedAlbums(limit: 2).first;

      expect(
        [for (final a in albums) a.album.id],
        [seedAlbumId(3), seedAlbumId(12)],
      );
    });

    test('a new play moves its album to the top', () async {
      final emitted = listings.recentlyPlayedAlbums().take(2).toList();
      await pumpEventQueue();
      await play(seedTrackId(20, 3).value, 900);

      final lists = await emitted;
      expect(lists.last.first.album.id, seedAlbumId(20));
      expect(lists.last, hasLength(5));
    });

    test('a limit below 1 is refused', () {
      expect(
        () => listings.recentlyPlayedAlbums(limit: 0),
        throwsArgumentError,
      );
    });
  });

  group('recent sources (WI-055)', () {
    Future<void> playFrom(
      MediaId track,
      int minutes,
      String? kind, [
      String? id,
    ]) => db
        .into(db.playEvents)
        .insert(
          PlayEventsCompanion.insert(
            trackId: track.value,
            playedAt: seedPlaysStart.add(Duration(minutes: minutes)),
            listenedMs: 60000,
            sourceKind: Value(kind),
            sourceId: Value(id),
          ),
        );
    DateTime at(int minutes) => seedPlaysStart.add(Duration(minutes: minutes));
    Future<int> playlistId(String name) async => (await (db.select(
      db.playlists,
    )..where((p) => p.name.equals(name))).getSingle()).id;
    List<(String, DateTime)> keys(List<RecentSource> sources) => [
      for (final s in sources)
        switch (s) {
          RecentAlbumSource(:final album) => (
            'album ${album.id.value}',
            s.lastPlayed,
          ),
          RecentArtistSource(:final artist) => (
            'artist ${artist.id.value}',
            s.lastPlayed,
          ),
          RecentPlaylistSource(:final playlist) => (
            'playlist ${playlist.playlist.name}',
            s.lastPlayed,
          ),
          RecentLikedSongsSource() => ('liked', s.lastPlayed),
        },
    ];

    test('old history (no source) lists nothing', () async {
      expect(await listings.recentSources().first, isEmpty);
    });

    test('each source once, at its newest play, newest first; plays with '
        'no source left out', () async {
      final monday = await playlistId('Monday, gently');
      final artist = seedTrack(7, 0).artistId;
      await playFrom(seedTrackId(5, 0), 600, 'album', seedAlbumId(5).value);
      await playFrom(seedTrackId(5, 1), 610, 'album', seedAlbumId(5).value);
      await playFrom(seedTrackId(7, 0), 620, 'artist', artist.value);
      await playFrom(seedTrackId(9, 1), 650, 'liked');
      await playFrom(seedTrackId(0, 0), 690, 'playlist', '$monday');
      await playFrom(seedTrackId(0, 1), 700, 'playlist', '$monday');
      await playFrom(seedTrackId(1, 0), 900, null);

      final sources = await listings.recentSources().first;
      expect(keys(sources), [
        ('playlist Monday, gently', at(700)),
        ('liked', at(650)),
        ('artist ${artist.value}', at(620)),
        ('album ${seedAlbumId(5).value}', at(610)),
      ]);
      final playlist = sources.first as RecentPlaylistSource;
      expect(playlist.playlist.trackCount, 4);
      final album = sources.last as RecentAlbumSource;
      expect(album.album.title, seedAlbums[5]);
    });

    test('deleted playlists and albums or artists no longer in the library '
        'are left out and take no place under the limit', () async {
      final monday = await playlistId('Monday, gently');
      final drive = await playlistId('Long drive');
      await playFrom(seedTrackId(5, 0), 600, 'album', seedAlbumId(5).value);
      await playFrom(seedTrackId(0, 0), 700, 'playlist', '$monday');
      await playFrom(seedTrackId(0, 1), 800, 'playlist', '$drive');
      await playFrom(MediaId.mediaStore(99999), 810, 'album', 'ms:99998');
      await playFrom(MediaId.mediaStore(99999), 820, 'artist', 'ms:99997');
      await playFrom(seedTrackId(0, 1), 830, 'playlist', '999');
      await (db.delete(db.playlists)..where((p) => p.id.equals(drive))).go();

      expect(keys(await listings.recentSources(limit: 2).first), [
        ('playlist Monday, gently', at(700)),
        ('album ${seedAlbumId(5).value}', at(600)),
      ]);
    });

    test('follows plays and a deleted playlist', () async {
      final monday = await playlistId('Monday, gently');
      final emitted = listings.recentSources().take(3).toList();
      await pumpEventQueue();
      await playFrom(seedTrackId(0, 0), 700, 'playlist', '$monday');
      await pumpEventQueue();
      await (db.delete(db.playlists)..where((p) => p.id.equals(monday))).go();

      expect(
        [for (final list in await emitted) keys(list)],
        [
          <(String, DateTime)>[],
          [('playlist Monday, gently', at(700))],
          <(String, DateTime)>[],
        ],
      );
    });

    test('WI-030\'s lists count only plays with no source', () async {
      final monday = await playlistId('Monday, gently');
      await playFrom(seedTrackId(20, 3), 900, 'album', seedAlbumId(20).value);
      await playFrom(seedTrackId(9, 1), 910, 'playlist', '$monday');

      final albums = await listings.recentlyPlayedAlbums().first;
      expect(albums.first.album.id, seedAlbumId(3), reason: 'as seeded');
      expect(
        [for (final a in albums) a.lastPlayed],
        [at(500), at(400), at(300), at(200), at(10)],
      );
      expect(await listings.likedSongsLastPlayed().first, at(100));

      await playFrom(seedTrackId(20, 3), 920, null);
      expect(
        (await listings.recentlyPlayedAlbums().first).first.album.id,
        seedAlbumId(20),
      );
    });

    test('a limit below 1 is refused', () {
      expect(() => listings.recentSources(limit: 0), throwsArgumentError);
    });
  });

  group('liked songs last played', () {
    test('the last play of a liked track', () async {
      // Of the liked tracks only 0/0 was played (last at minute 100).
      expect(
        await listings.likedSongsLastPlayed().first,
        seedPlaysStart.add(const Duration(minutes: 100)),
      );
    });

    test('a liked track gone from the library does not count', () async {
      await play('ms:99999', 900);

      expect(
        await listings.likedSongsLastPlayed().first,
        seedPlaysStart.add(const Duration(minutes: 100)),
      );
    });

    test('follows plays and likes', () async {
      final emitted = listings.likedSongsLastPlayed().take(3).toList();
      await pumpEventQueue();
      await play(seedTrackId(9, 1).value, 900);
      await pumpEventQueue();
      await db.delete(db.likes).go();

      expect(await emitted, [
        seedPlaysStart.add(const Duration(minutes: 100)),
        seedPlaysStart.add(const Duration(minutes: 900)),
        null,
      ]);
    });
  });

  // WI-031: Studio Home's daily mixes count plays up to the start of a day.
  group('track plays', () {
    int playsOf(List<TrackPlays> list, MediaId id) =>
        list.singleWhere((entry) => entry.track.id == id).plays;

    test('every track once, by id, with its plays before the cutoff', () async {
      final list = await listings
          .trackPlays(before: seedPlaysStart.add(const Duration(days: 1)))
          .first;

      expect(list, hasLength(seedTracks.length));
      final ids = [for (final entry in list) entry.track.id.value];
      expect(ids, [...ids]..sort());
      for (final (album, n, count, _) in seedPlays) {
        expect(playsOf(list, seedTrackId(album, n)), count);
      }
      final played = {
        for (final (album, n, _, _) in seedPlays) seedTrackId(album, n),
      };
      expect(
        list
            .where((e) => !played.contains(e.track.id))
            .every((e) => e.plays == 0),
        isTrue,
      );
    });

    test('plays at or after the cutoff are not counted', () async {
      // 0/0: five plays, at minutes 96 to 100.
      final list = await listings
          .trackPlays(before: seedPlaysStart.add(const Duration(minutes: 98)))
          .first;

      expect(playsOf(list, seedTrackId(0, 0)), 2);
      expect(playsOf(list, seedTrackId(3, 2)), 0); // minute 500
    });

    test('tracks come with their tag override', () async {
      final list = await listings.trackPlays(before: seedPlaysStart).first;

      expect(
        list.where((e) => e.track.title == seedOverrideTitle),
        hasLength(1),
      );
    });

    test('follows plays before the cutoff and leaves later ones out', () async {
      final cutoff = seedPlaysStart.add(const Duration(days: 1));
      final emitted = listings.trackPlays(before: cutoff).take(2).toList();
      await pumpEventQueue();
      await play(seedTrackId(1, 1).value, 600);
      await pumpEventQueue();
      await play(seedTrackId(1, 1).value, 24 * 60 + 5); // after the cutoff

      final lists = await emitted;
      expect(playsOf(lists[0], seedTrackId(1, 1)), 0);
      expect(playsOf(lists[1], seedTrackId(1, 1)), 1);
      expect(
        playsOf(
          await listings.trackPlays(before: cutoff).first,
          seedTrackId(1, 1),
        ),
        1,
      );
    });
  });

  // WI-031: Studio Home's stats teaser.
  group('listening since', () {
    /// A play of [trackId] at [minutes] after the seed's plays started,
    /// [ms] long.
    Future<void> listen(String trackId, int minutes, int ms) => db
        .into(db.playEvents)
        .insert(
          PlayEventsCompanion.insert(
            trackId: trackId,
            playedAt: seedPlaysStart.add(Duration(minutes: minutes)),
            listenedMs: ms,
          ),
        );

    test('nothing since a time after every play', () async {
      expect(
        await listings
            .listeningSince(seedPlaysStart.add(const Duration(days: 1)))
            .first,
        ListeningSummary.none,
      );
    });

    test(
      'the listened time of plays from the time on, and the top artist',
      () async {
        // Seeded plays are 60 s each; from minute 300 on: 6/4 at 297–300
        // (one at 300), 12/9 at 399–400, 3/2 at 500.
        final summary = await listings
            .listeningSince(seedPlaysStart.add(const Duration(minutes: 300)))
            .first;

        expect(summary.listened, const Duration(minutes: 4));
        // Album 12 is artist 5's (Élan Vital): two of the four plays.
        expect(summary.topArtist, seedArtists[4]);
      },
    );

    test('the top artist is by listened time, with the tag override', () async {
      final since = seedPlaysStart.add(const Duration(days: 1));
      // Track 10/9 carries the override (title only): its artist stays.
      await listen(seedTrackId(0, 1).value, 24 * 60 + 1, 60000);
      await listen(seedTrackId(0, 1).value, 24 * 60 + 2, 60000);
      await listen(seedTrackId(3, 1).value, 24 * 60 + 3, 150000);

      final summary = await listings.listeningSince(since).first;
      expect(summary.listened, const Duration(minutes: 4, seconds: 30));
      expect(summary.topArtist, seedArtists[1]); // album 3: Juno Varela

      await DriftTrackRepository(db).saveOverride(
        TagOverride(
          trackId: seedTrackId(3, 1),
          artist: 'Juno V.',
          updatedAt: seedPlaysStart,
        ),
      );
      expect((await listings.listeningSince(since).first).topArtist, 'Juno V.');
    });

    test('a removed track counts toward the time but has no artist', () async {
      final since = seedPlaysStart.add(const Duration(days: 1));
      await listen('ms:99999', 24 * 60 + 1, 600000);

      expect(
        await listings.listeningSince(since).first,
        const ListeningSummary(Duration(minutes: 10), null),
      );
    });

    test('follows new plays', () async {
      final since = seedPlaysStart.add(const Duration(days: 1));
      final emitted = listings.listeningSince(since).take(2).toList();
      await pumpEventQueue();
      await listen(seedTrackId(0, 0).value, 24 * 60 + 5, 90000);

      expect(await emitted, [
        ListeningSummary.none,
        ListeningSummary(const Duration(seconds: 90), seedArtists[0]),
      ]);
    });
  });

  // WI-048: the plays Listening stats and You's week add up.
  group('listened plays', () {
    final from = DateTime.utc(2026, 9, 7);
    final until = DateTime.utc(2026, 9, 14);

    Future<void> listenAt(DateTime at, int ms, String trackId) => db
        .into(db.playEvents)
        .insert(
          PlayEventsCompanion.insert(
            trackId: trackId,
            playedAt: storedDateTime(at),
            listenedMs: ms,
          ),
        );

    test('the plays from [from] up to [until], oldest first, with their '
        'tracks (overrides applied) or none when removed', () async {
      await listenAt(from.subtract(const Duration(milliseconds: 1)), 1, 'ms:1');
      await listenAt(from.add(const Duration(days: 2)), 3000, 'ms:99999');
      await listenAt(from, 2000, seedTrackId(10, 9).value);
      await listenAt(
        until.subtract(const Duration(seconds: 1)),
        4000,
        seedTrackId(0, 0).value,
      );
      await listenAt(until, 5000, seedTrackId(0, 0).value);

      final plays = await listings
          .listenedPlays(from: from, until: until)
          .first;
      expect(
        [for (final p in plays) p.playedAt],
        [
          from,
          from.add(const Duration(days: 2)),
          until.subtract(const Duration(seconds: 1)),
        ],
      );
      expect(plays.first.trackId, seedTrackId(10, 9));
      expect(plays.first.track?.title, seedOverrideTitle);
      expect(plays.first.listened, const Duration(seconds: 2));
      expect(plays[1].trackId, MediaId.parse('ms:99999'));
      expect(plays[1].track, isNull);
      expect(plays[1].listened, const Duration(seconds: 3));
      expect(plays[2].track?.id, seedTrackId(0, 0));
      expect(plays.every((p) => p.playedAt.isUtc), isTrue);
    });

    test('follows new plays and a cleared history', () async {
      final emitted = listings
          .listenedPlays(from: from, until: until)
          .take(3)
          .toList();
      await pumpEventQueue();
      await listenAt(
        from.add(const Duration(hours: 9)),
        45000,
        seedTrackId(0, 0).value,
      );
      await pumpEventQueue();
      await db.delete(db.playEvents).go();
      final lists = await emitted;
      expect([for (final list in lists) list.length], [0, 1, 0]);
    });

    test('a span that ends before it starts is refused', () {
      expect(
        () => listings.listenedPlays(from: until, until: from),
        throwsArgumentError,
      );
    });
  });

  // WI-052: the album and artist lists read "newest added" and "last
  // played" from one grouped pass (`perAlbumSql` / `perArtistSql`) instead
  // of a sub-query per row. Oracle: the per-row sub-queries they replaced.
  test('grouped album and artist values equal the per-row sub-queries, '
      'with tag edits', () async {
    Future<void> edit(MediaId track, {String? album, String? artist}) => db
        .into(db.tagOverrides)
        .insert(
          TagOverridesCompanion.insert(
            trackId: track.value,
            album: Value(album),
            artist: Value(artist),
            updatedAt: seedPlaysStart,
          ),
        );
    // Into another album of the same artist, into a new album (`tag:`),
    // and to another artist; two of them played last.
    await edit(seedTrackId(0, 3), album: seedAlbums[1]);
    await edit(seedTrackId(5, 0), album: 'A Brand New Tag Album');
    await edit(seedTrackId(7, 2), artist: seedArtists[1]);
    await play(seedTrackId(0, 3).value, 1000);
    await play(seedTrackId(7, 2).value, 1100);

    Future<List<List<Object?>>> rows(String sql) async => [
      for (final row in await db.customSelect(sql).get())
        [row.data['id'], row.data['last_played'], row.data['newest_added']],
    ];

    for (final (table, alias, perRow, grouped) in [
      ('albums', 'a', inAlbumSql, perAlbumSql),
      ('artists', 'ar', byArtistSql, perArtistSql),
    ]) {
      final oracle = await rows('''
SELECT $alias.id,
  (SELECT MAX(e.played_at) FROM play_events e
     INNER JOIN tracks t ON t.id = e.track_id
     LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE ${perRow('t', 'o', '$alias.id')}) AS last_played,
  (SELECT MAX(t.date_added) FROM tracks t
     LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE ${perRow('t', 'o', '$alias.id')}) AS newest_added
FROM $table $alias ORDER BY $alias.id''');
      final now = await rows('''
SELECT $alias.id, p.value AS last_played, n.value AS newest_added
FROM $table $alias
  LEFT JOIN (${grouped('MAX(e.played_at)', plays: true)}) p
    ON p.group_id = $alias.id
  LEFT JOIN (${grouped('MAX(t.date_added)')}) n ON n.group_id = $alias.id
ORDER BY $alias.id''');
      expect(now, oracle, reason: table);
      // The edits and plays do move values (the oracle is not trivial).
      expect(oracle.where((r) => r[1] != null), isNotEmpty);
    }
    final recent = await listings.albums(LibrarySort.recent).first;
    // Album 7's song played last; album 1 holds the song edited into it.
    expect([recent[0].id, recent[1].id], [seedAlbumId(7), seedAlbumId(1)]);
  });
}
