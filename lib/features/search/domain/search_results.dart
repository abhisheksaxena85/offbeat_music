import '../../library/domain/album.dart';
import '../../library/domain/artist.dart';
import '../../library/domain/playlist_summary.dart';
import '../../library/domain/track.dart';
import 'search_text.dart';

/// One result that can be the top result (S-12).
sealed class SearchHit {
  const SearchHit(this.tier);

  /// How well its name matched.
  final MatchTier tier;
}

final class SongHit extends SearchHit {
  const SongHit(this.track, super.tier);

  final Track track;

  @override
  bool operator ==(Object other) =>
      other is SongHit && other.track == track && other.tier == tier;

  @override
  int get hashCode => Object.hash(track, tier);

  @override
  String toString() => 'SongHit($track, ${tier.name})';
}

final class AlbumHit extends SearchHit {
  const AlbumHit(this.album, super.tier);

  final Album album;

  @override
  bool operator ==(Object other) =>
      other is AlbumHit && other.album == album && other.tier == tier;

  @override
  int get hashCode => Object.hash(album, tier);

  @override
  String toString() => 'AlbumHit($album, ${tier.name})';
}

final class ArtistHit extends SearchHit {
  const ArtistHit(this.artist, super.tier);

  final Artist artist;

  @override
  bool operator ==(Object other) =>
      other is ArtistHit && other.artist == artist && other.tier == tier;

  @override
  int get hashCode => Object.hash(artist, tier);

  @override
  String toString() => 'ArtistHit($artist, ${tier.name})';
}

final class PlaylistHit extends SearchHit {
  const PlaylistHit(this.playlist, super.tier);

  final PlaylistSummary playlist;

  @override
  bool operator ==(Object other) =>
      other is PlaylistHit && other.playlist == playlist && other.tier == tier;

  @override
  int get hashCode => Object.hash(playlist, tier);

  @override
  String toString() => 'PlaylistHit($playlist, ${tier.name})';
}

/// A song found by its lyrics, with the line that matched ("In the
/// lyrics").
final class LyricMatch {
  const LyricMatch(this.track, this.line);

  final Track track;
  final LyricLine line;

  @override
  bool operator ==(Object other) =>
      other is LyricMatch && other.track == track && other.line == line;

  @override
  int get hashCode => Object.hash(track, line);

  @override
  String toString() => 'LyricMatch($track, $line)';
}

/// How many results each group keeps.
final class SearchLimits {
  const SearchLimits({
    this.songs = 50,
    this.albums = 20,
    this.artists = 20,
    this.playlists = 20,
    this.lyrics = 20,
  }) : assert(songs > 0),
       assert(albums > 0),
       assert(artists > 0),
       assert(playlists > 0),
       assert(lyrics > 0);

  final int songs;
  final int albums;
  final int artists;
  final int playlists;
  final int lyrics;
}

/// The results for one query (S-12): the top result and one group per type,
/// each best first. The top result is not repeated in its group; a song is
/// in "In the lyrics" only when its title, artist and album do not match.
final class SearchResults {
  const SearchResults({
    required this.query,
    this.top,
    this.songs = const [],
    this.albums = const [],
    this.artists = const [],
    this.playlists = const [],
    this.lyrics = const [],
  });

  /// No results for [query].
  const SearchResults.empty(this.query)
    : top = null,
      songs = const [],
      albums = const [],
      artists = const [],
      playlists = const [],
      lyrics = const [];

  /// As typed.
  final String query;
  final SearchHit? top;
  final List<Track> songs;
  final List<Album> albums;
  final List<Artist> artists;
  final List<PlaylistSummary> playlists;
  final List<LyricMatch> lyrics;

  /// True when nothing matched (S-73 "No results").
  bool get isEmpty =>
      top == null &&
      songs.isEmpty &&
      albums.isEmpty &&
      artists.isEmpty &&
      playlists.isEmpty &&
      lyrics.isEmpty;

  @override
  String toString() =>
      'SearchResults("$query", top: $top, ${songs.length} songs, '
      '${albums.length} albums, ${artists.length} artists, '
      '${playlists.length} playlists, ${lyrics.length} lyrics)';
}
