import 'album.dart';
import 'artist.dart';
import 'genre.dart';
import 'library_sort.dart';
import 'playlist_summary.dart';
import 'track.dart';

/// The lists of the Library and Home (S-13, S-10 "Recently added").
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
}
