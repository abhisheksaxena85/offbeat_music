// WI-030: the pure parts of Home (S-10): the greeting by time of day, how
// "Jump back in" places "Liked songs" among the albums, and the content
// value. WI-055: how it merges the sources plays were started from with
// WI-030's rule for plays with no source. Fictional albums and playlists
// only.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_content.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/playlist_summary.dart';
import 'package:offbeat_music/features/playlists/domain/playlist.dart';

import '../../../library/domain/fixtures.dart';

/// Fictional album [n].
Album album(int n) => Album(
  id: MediaId.mediaStore(100 + n),
  title: 'Album $n',
  artist: 'Juno Varela',
  artistId: MediaId.mediaStore(2),
  trackCount: 10,
);

final DateTime base = DateTime.utc(2026, 12, 1, 20);

/// [album] [n], last played [minutes] after [base].
PlayedAlbum played(int n, int minutes) =>
    PlayedAlbum(album(n), base.add(Duration(minutes: minutes)));

void main() {
  group('greeting', () {
    HomeGreeting at(int hour, [int minute = 0]) =>
        HomeGreeting.at(DateTime(2026, 12, 1, hour, minute));

    test('morning from 05:00, afternoon from 12:00, evening from 17:00 '
        'until 05:00', () {
      expect(at(0), HomeGreeting.evening);
      expect(at(4, 59), HomeGreeting.evening);
      expect(at(5), HomeGreeting.morning);
      expect(at(11, 59), HomeGreeting.morning);
      expect(at(12), HomeGreeting.afternoon);
      expect(at(16, 59), HomeGreeting.afternoon);
      expect(at(17), HomeGreeting.evening);
      expect(at(23, 59), HomeGreeting.evening);
    });

    test('the next change: the next boundary, the next morning after '
        '17:00', () {
      DateTime next(DateTime time) => HomeGreeting.nextChangeAfter(time);

      expect(next(DateTime(2026, 12, 1, 0, 30)), DateTime(2026, 12, 1, 5));
      expect(next(DateTime(2026, 12, 1, 5)), DateTime(2026, 12, 1, 12));
      expect(next(DateTime(2026, 12, 1, 13, 15)), DateTime(2026, 12, 1, 17));
      expect(next(DateTime(2026, 12, 1, 17)), DateTime(2026, 12, 2, 5));
      expect(next(DateTime(2026, 12, 31, 23, 59, 59)), DateTime(2027, 1, 1, 5));
    });

    test('the greeting is the same until the next change and differs '
        'from it on', () {
      for (var minute = 0; minute < 24 * 60; minute += 7) {
        final time = DateTime(2026, 12, 1).add(Duration(minutes: minute));
        final next = HomeGreeting.nextChangeAfter(time);
        final justBefore = next.subtract(const Duration(microseconds: 1));

        expect(HomeGreeting.at(justBefore), HomeGreeting.at(time));
        expect(HomeGreeting.at(next), isNot(HomeGreeting.at(time)));
      }
    });
  });

  group('jump back in', () {
    test('albums in their order when no liked song was played', () {
      expect(jumpBackInTiles([played(1, 30), played(2, 20)], null), [
        HomeAlbumTile(album(1), base.add(const Duration(minutes: 30))),
        HomeAlbumTile(album(2), base.add(const Duration(minutes: 20))),
      ]);
    });

    test('"Liked songs" placed by when a liked song was last played', () {
      final tiles = jumpBackInTiles([
        played(1, 30),
        played(2, 20),
        played(3, 10),
      ], base.add(const Duration(minutes: 25)));

      expect(tiles.map((t) => t.runtimeType), [
        HomeAlbumTile,
        HomeLikedSongsTile,
        HomeAlbumTile,
        HomeAlbumTile,
      ]);
      expect(
        tiles[1],
        HomeLikedSongsTile(base.add(const Duration(minutes: 25))),
      );
    });

    test('first when newest, last when oldest', () {
      final newest = base.add(const Duration(hours: 1));
      expect(
        jumpBackInTiles([played(1, 30)], newest).first,
        isA<HomeLikedSongsTile>(),
      );
      expect(
        jumpBackInTiles([played(1, 30)], base).last,
        isA<HomeLikedSongsTile>(),
      );
      expect(jumpBackInTiles(const [], base), [HomeLikedSongsTile(base)]);
    });

    test('on the same time the album comes first', () {
      final tiles = jumpBackInTiles([
        played(1, 30),
        played(2, 20),
      ], base.add(const Duration(minutes: 30)));

      expect(tiles[0], isA<HomeAlbumTile>());
      expect(tiles[1], isA<HomeLikedSongsTile>());
    });

    test('kept to the limit, "Liked songs" included', () {
      final albums = [for (var n = 0; n < 6; n++) played(n, 60 - n)];

      final withLikedLate = jumpBackInTiles(albums, base);
      expect(withLikedLate, hasLength(HomeLimits.jumpBackIn));
      expect(withLikedLate.whereType<HomeLikedSongsTile>(), isEmpty);

      final withLikedEarly = jumpBackInTiles(
        albums,
        base.add(const Duration(minutes: 58, seconds: 30)),
        limit: 4,
      );
      expect(withLikedEarly, hasLength(4));
      expect(withLikedEarly[2], isA<HomeLikedSongsTile>());
    });

    test('nothing played: no tiles', () {
      expect(jumpBackInTiles(const [], null), isEmpty);
    });
  });

  group('jump back in with sources (WI-055)', () {
    DateTime t(int minutes) => base.add(Duration(minutes: minutes));
    PlaylistSummary playlist(int n) => PlaylistSummary(
      playlist: Playlist(
        id: n,
        name: 'Playlist $n',
        createdAt: base,
        updatedAt: base,
      ),
      trackCount: 3,
    );
    RecentSource fromAlbum(int n, int minutes) =>
        RecentAlbumSource(album(n), t(minutes));
    RecentSource fromPlaylist(int n, int minutes) =>
        RecentPlaylistSource(playlist(n), t(minutes));

    test('sources alone: albums, playlists and Liked songs, newest first; '
        'artists left out', () {
      final tiles = jumpBackInTiles(
        const [],
        null,
        sources: [
          fromPlaylist(1, 50),
          RecentArtistSource(
            Artist(
              id: MediaId.mediaStore(2),
              name: 'Juno Varela',
              albumCount: 1,
              trackCount: 10,
            ),
            t(45),
          ),
          RecentLikedSongsSource(t(40)),
          fromAlbum(1, 30),
        ],
      );
      expect(tiles, [
        HomePlaylistTile(playlist(1), t(50)),
        HomeLikedSongsTile(t(40)),
        HomeAlbumTile(album(1), t(30)),
      ]);
    });

    test('an album from both sides is one tile at its newest play', () {
      expect(
        jumpBackInTiles([played(1, 10)], null, sources: [fromAlbum(1, 20)]),
        [HomeAlbumTile(album(1), t(20))],
      );
      expect(
        jumpBackInTiles([played(1, 30)], null, sources: [fromAlbum(1, 20)]),
        [HomeAlbumTile(album(1), t(30))],
      );
    });

    test('Liked songs from both sides is one tile at its newest play', () {
      expect(
        jumpBackInTiles(
          const [],
          t(10),
          sources: [RecentLikedSongsSource(t(20))],
        ),
        [HomeLikedSongsTile(t(20))],
      );
      expect(
        jumpBackInTiles(
          const [],
          t(30),
          sources: [RecentLikedSongsSource(t(20))],
        ),
        [HomeLikedSongsTile(t(30))],
      );
    });

    test('on the same time: album, then playlist, then Liked songs; one '
        'kind keeps the order given', () {
      final tiles = jumpBackInTiles(
        [played(2, 10)],
        t(10),
        sources: [
          RecentLikedSongsSource(t(10)),
          fromPlaylist(2, 10),
          fromPlaylist(1, 10),
          fromAlbum(1, 10),
        ],
      );
      expect(tiles, [
        HomeAlbumTile(album(1), t(10)),
        HomeAlbumTile(album(2), t(10)),
        HomePlaylistTile(playlist(2), t(10)),
        HomePlaylistTile(playlist(1), t(10)),
        HomeLikedSongsTile(t(10)),
      ]);
    });

    test('kept to the limit across both sides', () {
      final tiles = jumpBackInTiles(
        [played(1, 60), played(2, 40), played(3, 20)],
        null,
        sources: [fromPlaylist(1, 50), fromPlaylist(2, 30), fromAlbum(4, 10)],
        limit: 4,
      );
      expect(
        [for (final tile in tiles) tile.lastPlayed],
        [t(60), t(50), t(40), t(30)],
      );
    });
  });

  group('content', () {
    test('the library is empty when there are no albums', () {
      const empty = HomeContent(
        jumpBackIn: [],
        recentlyAdded: [],
        recentlyPlayed: [],
      );
      final filled = HomeContent(
        jumpBackIn: const [],
        recentlyAdded: [album(1)],
        recentlyPlayed: [sampleTrack()],
      );

      expect(empty.libraryIsEmpty, isTrue);
      expect(filled.libraryIsEmpty, isFalse);
    });

    test('equal when every list is equal', () {
      HomeContent content(int n) => HomeContent(
        jumpBackIn: [HomeLikedSongsTile(base)],
        recentlyAdded: [album(n)],
        recentlyPlayed: [sampleTrack()],
      );

      expect(content(1), content(1));
      expect(content(1).hashCode, content(1).hashCode);
      expect(content(1), isNot(content(2)));
    });
  });
}
