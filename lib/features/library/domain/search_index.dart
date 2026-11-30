import 'album.dart';
import 'artist.dart';
import 'media_id.dart';
import 'playlist_summary.dart';
import 'track.dart';

/// A song whose title, artist or album matched a search, with what
/// ranking needs: its title (tag override applied) and plays. Full tracks
/// are read afterwards for the few that are shown ([SearchIndex.tracks]).
final class SongCandidate {
  const SongCandidate({
    required this.id,
    required this.title,
    required this.plays,
  });

  final MediaId id;
  final String title;

  /// Counted plays in history.
  final int plays;
}

/// A song whose lyrics matched a search, with its lyrics (plain text or LRC
/// source) so the matching line can be found.
final class LyricsCandidate {
  const LyricsCandidate({
    required this.id,
    required this.title,
    required this.lyrics,
    required this.plays,
  });

  final MediaId id;
  final String title;
  final String lyrics;
  final int plays;
}

/// What the library offers to search (S-12; WI-023). Words are passed as
/// typed; each matches the start of a word, ignoring case and accents, and
/// every word must match. Search syntax in a word is plain text.
abstract interface class SearchIndex {
  /// Songs with every word in their title (tag override applied). Empty
  /// for no words.
  Future<List<SongCandidate>> songsByTitle(List<String> words);

  /// Songs with every word in their title, artist or album together (words
  /// may match different fields) but not every word in the title alone: the
  /// songs found by their artist or album. Empty for no words.
  Future<List<SongCandidate>> songsByArtistOrAlbum(List<String> words);

  /// Up to [limit] songs with every word in their lyrics and not in their
  /// title, artist or album (those are song results), best FTS5 rank
  /// first.
  /// Empty for no words.
  Future<List<LyricsCandidate>> lyrics(
    List<String> words, {
    required int limit,
  });

  /// The tracks with [ids], tag overrides applied, in the order of [ids];
  /// ids not in the library are left out.
  Future<List<Track>> tracks(List<MediaId> ids);

  /// Every album (names are matched by the caller).
  Future<List<Album>> albums();

  /// Every artist.
  Future<List<Artist>> artists();

  /// Every playlist made in the app.
  Future<List<PlaylistSummary>> playlists();
}
