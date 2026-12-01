import 'album.dart';
import 'artist.dart';
import 'genre.dart';
import 'library_sort.dart';
import 'playlist_summary.dart';
import 'track.dart';

/// The lists of the Library and Home (S-13; S-10 "Jump back in", "Recently
/// added" and "Recently played").
///
/// Every list is a stream: it emits the current list at once and again
/// whenever the data behind it changes (a scan, a play, a tag edit), so
/// screens fill while a scan runs. Tracks come with their tag overrides
/// applied.
abstract interface class LibraryListings {
  /// Every track, in [sort] (any [LibrarySort]).
  Stream<List<Track>> songs(LibrarySort sort);

  /// Every album, in [sort] (any [LibrarySort]).
  Stream<List<Album>> albums(LibrarySort sort);

  /// Every artist, in [sort]. Throws [ArgumentError] for
  /// [LibrarySort.artist] (see [LibraryList.sorts]).
  Stream<List<Artist>> artists(LibrarySort sort);

  /// Every playlist made in the app, in [sort]. Throws [ArgumentError] for
  /// [LibrarySort.artist].
  Stream<List<PlaylistSummary>> playlists(LibrarySort sort);

  /// Every genre, A to Z.
  Stream<List<Genre>> genres();

  /// The [limit] tracks added last, newest first.
  Stream<List<Track>> recentlyAdded({int limit});

  /// The [limit] albums with the newest tracks, newest first (title, then
  /// id, on a tie), as [LibrarySort.dateAdded] orders albums (S-10's
  /// "Recently added" shelf, WI-030).
  Stream<List<Album>> recentlyAddedAlbums({int limit});

  /// The [limit] tracks played last, the most recently played first; each
  /// track once, tracks never played left out (S-10 "Recently played",
  /// WI-030).
  Stream<List<Track>> recentlyPlayed({int limit});

  /// The [limit] albums one of whose tracks was played last, the most
  /// recently played first, with that time; albums never played are left
  /// out (S-10 "Jump back in", WI-030). A play does not record where it was
  /// started from, so each play counts toward its track's album.
  Stream<List<PlayedAlbum>> recentlyPlayedAlbums({int limit});

  /// When a track that is liked and still in the library was last played,
  /// or null when none has been ("Liked songs" in S-10's "Jump back in",
  /// WI-030). Plays from before the like count too.
  Stream<DateTime?> likedSongsLastPlayed();

  /// Every track with the number of its plays before [before], ordered by
  /// id (Studio Home's daily mixes, WI-031: counting only plays before the
  /// start of the day keeps the day's mixes the same while the user
  /// listens). Tracks never played have 0.
  Stream<List<TrackPlays>> trackPlays({required DateTime before});

  /// How long the user listened from [since] on, and to whom most
  /// (Studio Home's stats teaser, WI-031): the listened time of every
  /// counted play, also of tracks since removed; the top artist by listened
  /// time among tracks still in the library (tag override applied; then A
  /// to Z as stored), or null when there is none.
  Stream<ListeningSummary> listeningSince(DateTime since);
}

/// What [LibraryListings.listeningSince] reports.
final class ListeningSummary {
  const ListeningSummary(this.listened, this.topArtist);

  static const ListeningSummary none = ListeningSummary(Duration.zero, null);

  final Duration listened;
  final String? topArtist;

  @override
  bool operator ==(Object other) =>
      other is ListeningSummary &&
      other.listened == listened &&
      other.topArtist == topArtist;

  @override
  int get hashCode => Object.hash(listened, topArtist);

  @override
  String toString() => 'ListeningSummary($listened, $topArtist)';
}

/// A track and how often it was played ([LibraryListings.trackPlays]).
final class TrackPlays {
  const TrackPlays(this.track, this.plays);

  final Track track;

  /// Counted plays (`play_events`), 0 or more.
  final int plays;

  @override
  bool operator ==(Object other) =>
      other is TrackPlays && other.track == track && other.plays == plays;

  @override
  int get hashCode => Object.hash(track, plays);

  @override
  String toString() => 'TrackPlays($track, $plays)';
}

/// An album and when one of its tracks was last played
/// ([LibraryListings.recentlyPlayedAlbums]).
final class PlayedAlbum {
  const PlayedAlbum(this.album, this.lastPlayed);

  final Album album;

  /// The newest play of any of the album's tracks.
  final DateTime lastPlayed;

  @override
  bool operator ==(Object other) =>
      other is PlayedAlbum &&
      other.album == album &&
      other.lastPlayed == lastPlayed;

  @override
  int get hashCode => Object.hash(album, lastPlayed);

  @override
  String toString() => 'PlayedAlbum($album, $lastPlayed)';
}
