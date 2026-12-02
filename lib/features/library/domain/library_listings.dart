import 'album.dart';
import 'artist.dart';
import 'genre.dart';
import 'library_sort.dart';
import 'media_id.dart';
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

  /// History (S-26, WI-045): the [limit] newest plays, newest first (then
  /// the newest recorded), each with its track (tag overrides applied) and
  /// when it started. A track played twice is listed twice; plays of tracks
  /// no longer in the library are left out.
  Stream<List<PlayedTrack>> playHistory({int limit});

  /// What was started last (WI-055): the albums, artists, app playlists
  /// and Liked songs that plays recorded as their source, the most recently
  /// played first, each once, with its newest play; at most [limit].
  /// Deleted playlists and albums or artists no longer in the library are
  /// left out (and do not count toward [limit]). Plays with no source
  /// ("other", and every play recorded before sources existed) are not
  /// listed: [recentlyPlayedAlbums] and [likedSongsLastPlayed] cover them.
  Stream<List<RecentSource>> recentSources({int limit});

  /// The [limit] albums one of whose tracks was played last, the most
  /// recently played first, with that time; albums never played are left
  /// out (S-10 "Jump back in", WI-030). Only plays that record no source
  /// count (WI-055: "other", and history from before sources existed), each
  /// toward its track's album; plays started from a source are listed by
  /// [recentSources].
  Stream<List<PlayedAlbum>> recentlyPlayedAlbums({int limit});

  /// When a track that is liked and still in the library was last played,
  /// or null when none has been ("Liked songs" in S-10's "Jump back in",
  /// WI-030). Plays from before the like count too; as in
  /// [recentlyPlayedAlbums], only plays that record no source (WI-055).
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

  /// How long the user listened on each of [days] local days from [from]'s
  /// day on (You's "This week" bars, WI-040): one value per day, oldest
  /// first, the listened time of every counted play that started that day,
  /// also of tracks since removed. Days are local calendar days, so a day
  /// with a clock change still ends at midnight. Throws [ArgumentError]
  /// when [days] is not positive.
  Stream<List<Duration>> listeningPerDay(DateTime from, {required int days});

  /// Every counted play that started from [from] (inclusive) to [until]
  /// (exclusive), oldest first, with its track (tag overrides applied), or
  /// no track when it is no longer in the library (Listening stats and
  /// You's week, WI-048: they pick the plays by their local date). Throws
  /// [ArgumentError] when [until] is before [from].
  Stream<List<ListenedPlay>> listenedPlays({
    required DateTime from,
    required DateTime until,
  });
}

/// One counted play for the stats ([LibraryListings.listenedPlays]).
final class ListenedPlay {
  const ListenedPlay({
    required this.trackId,
    required this.playedAt,
    required this.listened,
    this.track,
  });

  final MediaId trackId;

  /// When the play started (UTC).
  final DateTime playedAt;

  /// How much of it was heard.
  final Duration listened;

  /// The track, or null when it is no longer in the library.
  final Track? track;

  @override
  bool operator ==(Object other) =>
      other is ListenedPlay &&
      other.trackId == trackId &&
      other.playedAt == playedAt &&
      other.listened == listened &&
      other.track == track;

  @override
  int get hashCode => Object.hash(trackId, playedAt, listened, track);

  @override
  String toString() => 'ListenedPlay($trackId at $playedAt, $listened)';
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

/// Something plays were started from, and when the newest of them started
/// ([LibraryListings.recentSources], WI-055).
sealed class RecentSource {
  const RecentSource(this.lastPlayed);

  /// The newest play started from it.
  final DateTime lastPlayed;
}

final class RecentAlbumSource extends RecentSource {
  const RecentAlbumSource(this.album, super.lastPlayed);

  final Album album;

  @override
  bool operator ==(Object other) =>
      other is RecentAlbumSource &&
      other.album == album &&
      other.lastPlayed == lastPlayed;

  @override
  int get hashCode => Object.hash(album, lastPlayed);

  @override
  String toString() => 'RecentAlbumSource($album, $lastPlayed)';
}

final class RecentArtistSource extends RecentSource {
  const RecentArtistSource(this.artist, super.lastPlayed);

  final Artist artist;

  @override
  bool operator ==(Object other) =>
      other is RecentArtistSource &&
      other.artist == artist &&
      other.lastPlayed == lastPlayed;

  @override
  int get hashCode => Object.hash(artist, lastPlayed);

  @override
  String toString() => 'RecentArtistSource($artist, $lastPlayed)';
}

/// An app playlist.
final class RecentPlaylistSource extends RecentSource {
  const RecentPlaylistSource(this.playlist, super.lastPlayed);

  final PlaylistSummary playlist;

  @override
  bool operator ==(Object other) =>
      other is RecentPlaylistSource &&
      other.playlist == playlist &&
      other.lastPlayed == lastPlayed;

  @override
  int get hashCode => Object.hash(playlist, lastPlayed);

  @override
  String toString() => 'RecentPlaylistSource($playlist, $lastPlayed)';
}

final class RecentLikedSongsSource extends RecentSource {
  const RecentLikedSongsSource(super.lastPlayed);

  @override
  bool operator ==(Object other) =>
      other is RecentLikedSongsSource && other.lastPlayed == lastPlayed;

  @override
  int get hashCode => lastPlayed.hashCode;

  @override
  String toString() => 'RecentLikedSongsSource($lastPlayed)';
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

/// One play in the history ([LibraryListings.playHistory]).
final class PlayedTrack {
  const PlayedTrack({
    required this.playId,
    required this.track,
    required this.playedAt,
  });

  /// The play event's id: two plays of one track differ by it.
  final int playId;
  final Track track;

  /// When the play started (UTC).
  final DateTime playedAt;

  @override
  bool operator ==(Object other) =>
      other is PlayedTrack &&
      other.playId == playId &&
      other.track == track &&
      other.playedAt == playedAt;

  @override
  int get hashCode => Object.hash(playId, track, playedAt);

  @override
  String toString() => 'PlayedTrack($playId, ${track.id} at $playedAt)';
}
