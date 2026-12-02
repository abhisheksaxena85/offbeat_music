import 'album.dart';
import 'artist.dart';
import 'genre.dart';
import 'media_id.dart';
import 'track.dart';

/// What the album, artist and genre screens list (S-20, S-22, S-23).
///
/// Streams emit at once and again whenever the data behind them changes.
/// Tracks come with their tag overrides applied. "Popular" means most played
/// (counted plays in history), then most recently played, then title; tracks
/// never played still fill the list, A to Z.
abstract interface class CollectionQueries {
  /// The album with [id], or null when it is not in the library.
  Stream<Album?> album(MediaId id);

  /// The album's tracks by disc, then track number (unnumbered last), then
  /// title.
  Stream<List<Track>> albumTracks(MediaId albumId);

  /// The artist with [id], or null when it is not in the library.
  Stream<Artist?> artist(MediaId id);

  /// Every album with a track by the artist, newest year first (no year
  /// last), then title.
  Stream<List<Album>> artistAlbums(MediaId artistId);

  /// The artist's [limit] most popular tracks.
  Stream<List<Track>> artistPopularTracks(MediaId artistId, {int limit});

  /// Every track by the artist, by album, disc and track number.
  Stream<List<Track>> artistTracks(MediaId artistId);

  /// Every track tagged [genre] (exact tag), by artist, album, disc and
  /// track number.
  Stream<List<Track>> genreTracks(String genre);

  /// The [limit] most popular tracks tagged [genre].
  Stream<List<Track>> genrePopularTracks(String genre, {int limit});

  /// Up to [limit] albums with a track tagged [genre], the one whose
  /// [genre] track was added last first ("New albums").
  Stream<List<Album>> genreNewAlbums(String genre, {int limit});

  /// The artists with a track tagged [genre], most such tracks first, then
  /// name.
  Stream<List<Artist>> genreArtists(String genre);

  // A group of genres together (S-23 shows a mood as its genres, WI-045):
  // the same lists as the single genre's, over every track tagged one of
  // the group's genres. An empty group lists nothing.

  /// The [limit] most popular tracks tagged one of [genres]' tags.
  Stream<List<Track>> genreGroupPopularTracks(GenreGroup genres, {int limit});

  /// Up to [limit] albums with a track tagged one of [genres]' tags, the
  /// one whose such track was added last first.
  Stream<List<Album>> genreGroupNewAlbums(GenreGroup genres, {int limit});

  /// The artists with a track tagged one of [genres]' tags, most such
  /// tracks first, then name.
  Stream<List<Artist>> genreGroupArtists(GenreGroup genres);
}
