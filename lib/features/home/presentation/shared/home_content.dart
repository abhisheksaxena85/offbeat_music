import 'package:flutter/foundation.dart';

import '../../../library/domain/album.dart';
import '../../../library/domain/library_listings.dart';
import '../../../library/domain/playlist_summary.dart';
import '../../../library/domain/track.dart';

/// The greeting at the top of Home (S-10), by the phone's local time:
/// morning from 05:00, afternoon from 12:00, evening from 17:00 until 05:00
/// (the artboards greet with "Good evening"; there is no "Good night", which
/// reads as a goodbye).
enum HomeGreeting {
  morning,
  afternoon,
  evening;

  /// The hours (local time) at which each greeting starts.
  static const int morningFrom = 5;
  static const int afternoonFrom = 12;
  static const int eveningFrom = 17;

  /// The greeting at [time] (local time).
  static HomeGreeting at(DateTime time) {
    final hour = time.hour;
    if (hour >= eveningFrom || hour < morningFrom) return evening;
    if (hour >= afternoonFrom) return afternoon;
    return morning;
  }

  /// The first moment after [time] at which the greeting changes (local
  /// time; a day with a clock change is handled by [DateTime]'s calendar).
  static DateTime nextChangeAfter(DateTime time) {
    for (final hour in const [morningFrom, afternoonFrom, eveningFrom]) {
      final start = DateTime(time.year, time.month, time.day, hour);
      if (start.isAfter(time)) return start;
    }
    return DateTime(time.year, time.month, time.day + 1, morningFrom);
  }
}

/// One tile of "Jump back in" (S-10): something played recently, most
/// recent first: an album, an app playlist or "Liked songs".
///
/// Plays record where their queue was started from (WI-055), and a tile is
/// that source. Plays with no source ("other", and history from before
/// WI-055) follow WI-030's rule: each counts toward its track's album, and
/// toward "Liked songs" when the track is liked.
sealed class HomeTile {
  const HomeTile(this.lastPlayed);

  /// The newest play that put this tile on Home.
  final DateTime lastPlayed;
}

/// An album in "Jump back in"; opens the album (S-20).
final class HomeAlbumTile extends HomeTile {
  const HomeAlbumTile(this.album, super.lastPlayed);

  final Album album;

  @override
  bool operator ==(Object other) =>
      other is HomeAlbumTile &&
      other.album == album &&
      other.lastPlayed == lastPlayed;

  @override
  int get hashCode => Object.hash(album, lastPlayed);

  @override
  String toString() => 'HomeAlbumTile($album, $lastPlayed)';
}

/// An app playlist in "Jump back in" (WI-055); opens the playlist (S-21).
final class HomePlaylistTile extends HomeTile {
  const HomePlaylistTile(this.playlist, super.lastPlayed);

  final PlaylistSummary playlist;

  @override
  bool operator ==(Object other) =>
      other is HomePlaylistTile &&
      other.playlist == playlist &&
      other.lastPlayed == lastPlayed;

  @override
  int get hashCode => Object.hash(playlist, lastPlayed);

  @override
  String toString() => 'HomePlaylistTile($playlist, $lastPlayed)';
}

/// "Liked songs" in "Jump back in"; opens the Liked songs playlist (S-21).
final class HomeLikedSongsTile extends HomeTile {
  const HomeLikedSongsTile(super.lastPlayed);

  @override
  bool operator ==(Object other) =>
      other is HomeLikedSongsTile && other.lastPlayed == lastPlayed;

  @override
  int get hashCode => lastPlayed.hashCode;

  @override
  String toString() => 'HomeLikedSongsTile($lastPlayed)';
}

/// How much each Home section holds. Simple shows every tile; Studio's
/// Home (WI-031) shows the first four, as `B-S10-Home` draws.
abstract final class HomeLimits {
  /// "Jump back in" tiles (`A-S10-Home`: a 2 × 3 grid).
  static const int jumpBackIn = 6;

  /// Albums on the "Recently added" shelf.
  static const int recentlyAdded = 10;

  /// Rows of "Recently played".
  static const int recentlyPlayed = 5;
}

/// "Jump back in", most recently played first, at most [limit]:
///
/// - [sources] (WI-055): the albums, app playlists and "Liked songs" plays
///   were started from; artists are left out (Home has no artist tile);
/// - WI-030's rule for plays with no source: [albums] (each play toward its
///   track's album) and "Liked songs" when a liked track was played
///   ([likedSongsLastPlayed] not null).
///
/// Each album, playlist and "Liked songs" is one tile, at its newest play
/// from either side. On the same time an album comes before a playlist,
/// and both before "Liked songs" (with no source, the play that put an
/// album and "Liked songs" there was of one of the album's tracks); tiles
/// of one kind keep the order they were given in, [sources] first.
List<HomeTile> jumpBackInTiles(
  List<PlayedAlbum> albums,
  DateTime? likedSongsLastPlayed, {
  List<RecentSource> sources = const [],
  int limit = HomeLimits.jumpBackIn,
}) {
  // One tile per album, playlist and "Liked songs": its newest play wins,
  // and on a tie the one given first.
  final tiles = <Object, HomeTile>{};
  void add(Object key, HomeTile tile) {
    final known = tiles[key];
    if (known == null || tile.lastPlayed.isAfter(known.lastPlayed)) {
      tiles.remove(key);
      tiles[key] = tile;
    }
  }

  for (final source in sources) {
    switch (source) {
      case RecentAlbumSource(:final album, :final lastPlayed):
        add(album.id, HomeAlbumTile(album, lastPlayed));
      case RecentPlaylistSource(:final playlist, :final lastPlayed):
        add((
          'playlist',
          playlist.playlist.id,
        ), HomePlaylistTile(playlist, lastPlayed));
      case RecentLikedSongsSource(:final lastPlayed):
        add(#likedSongs, HomeLikedSongsTile(lastPlayed));
      case RecentArtistSource():
        break;
    }
  }
  for (final played in albums) {
    add(played.album.id, HomeAlbumTile(played.album, played.lastPlayed));
  }
  if (likedSongsLastPlayed != null) {
    add(#likedSongs, HomeLikedSongsTile(likedSongsLastPlayed));
  }

  int rank(HomeTile tile) => switch (tile) {
    HomeAlbumTile() => 0,
    HomePlaylistTile() => 1,
    HomeLikedSongsTile() => 2,
  };
  final ordered = [...tiles.values.indexed]
    ..sort((a, b) {
      final byTime = b.$2.lastPlayed.compareTo(a.$2.lastPlayed);
      if (byTime != 0) return byTime;
      final byKind = rank(a.$2) - rank(b.$2);
      return byKind != 0 ? byKind : a.$1 - b.$1;
    });
  return ordered.take(limit).map((entry) => entry.$2).toList(growable: false);
}

/// Everything Home lists (S-10), shared by Simple and Studio.
@immutable
final class HomeContent {
  const HomeContent({
    required this.jumpBackIn,
    required this.recentlyAdded,
    required this.recentlyPlayed,
  });

  /// "Jump back in" tiles, most recently played first.
  final List<HomeTile> jumpBackIn;

  /// The "Recently added" shelf: albums with the newest tracks first.
  final List<Album> recentlyAdded;

  /// "Recently played": tracks, most recently played first.
  final List<Track> recentlyPlayed;

  /// No music in the library: Home shows the empty state instead (WI-030
  /// AC2). Every track belongs to an album, so no albums means no tracks.
  bool get libraryIsEmpty => recentlyAdded.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is HomeContent &&
      listEquals(other.jumpBackIn, jumpBackIn) &&
      listEquals(other.recentlyAdded, recentlyAdded) &&
      listEquals(other.recentlyPlayed, recentlyPlayed);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(jumpBackIn),
    Object.hashAll(recentlyAdded),
    Object.hashAll(recentlyPlayed),
  );

  @override
  String toString() =>
      'HomeContent(${jumpBackIn.length} tiles, '
      '${recentlyAdded.length} added, ${recentlyPlayed.length} played)';
}
