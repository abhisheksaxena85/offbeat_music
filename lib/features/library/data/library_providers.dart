import 'dart:io';

import 'package:drift/drift.dart' show ArithmeticAggregates;
import 'package:flutter/painting.dart' show ImageProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../domain/album.dart';
import '../domain/artist.dart';
import '../domain/collection_queries.dart';
import '../domain/folder_tree.dart';
import '../domain/genre.dart';
import '../domain/library_listings.dart';
import '../domain/library_sort.dart';
import '../domain/media_id.dart';
import '../domain/pin.dart';
import '../domain/pin_repository.dart';
import '../domain/playlist_summary.dart';
import '../domain/recent_search_repository.dart';
import '../domain/search_index.dart';
import '../domain/track.dart';
import '../domain/track_repository.dart';
import 'album_artwork_image.dart';
import 'drift_collection_queries.dart';
import 'drift_folder_tree.dart';
import 'drift_library_listings.dart';
import 'drift_pin_repository.dart';
import 'drift_recent_search_repository.dart';
import 'drift_search_index.dart';
import 'drift_track_repository.dart';
import 'source/artwork_cache.dart';
import 'source/music_source.dart' show ArtworkSize;

part 'library_providers.g.dart';

// Providers for what the Library, Home, album, artist, genre and folder
// screens list (WI-023). Services are keep-alive and read the database from
// `appDatabaseProvider`; tests override that provider with an in-memory
// database. The list providers are streams: they hold the current list and
// update when the library, history, likes, playlists or pins change.

@Riverpod(keepAlive: true)
LibraryListings libraryListings(Ref ref) =>
    DriftLibraryListings(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
CollectionQueries collectionQueries(Ref ref) =>
    DriftCollectionQueries(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
FolderTree folderTree(Ref ref) =>
    DriftFolderTree(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
PinRepository pinRepository(Ref ref) =>
    DriftPinRepository(ref.watch(appDatabaseProvider));

/// Stored recent searches (used by `features/search`, which keeps the
/// order, dedupe and cap rules).
@Riverpod(keepAlive: true)
RecentSearchRepository recentSearchRepository(Ref ref) =>
    DriftRecentSearchRepository(ref.watch(appDatabaseProvider));

/// What search reads from the library (used by `features/search`).
@Riverpod(keepAlive: true)
SearchIndex searchIndex(Ref ref) =>
    DriftSearchIndex(ref.watch(appDatabaseProvider));

/// Tracks by id, with tag overrides applied (used by `features/player` to
/// build queues and restore the last session, WI-025).
@Riverpod(keepAlive: true)
TrackRepository trackRepository(Ref ref) =>
    DriftTrackRepository(ref.watch(appDatabaseProvider));

/// The album artwork thumbnails the scanner keeps (`<app support>/artwork`;
/// used by `features/player` for queue items and the accent, WI-025). Tests
/// override it with a cache in a temporary folder.
@Riverpod(keepAlive: true)
Future<ArtworkCache> artworkCache(Ref ref) => ArtworkCache.inAppSupport();

/// Finds an album's large artwork thumbnail (1024 px), or null when the
/// album has none.
typedef AlbumArtworkFinder = Future<File?> Function(MediaId albumId);

/// The album artwork queue items show (`OffbeatMediaItems.fromTrack`, used
/// by `features/player`, WI-025), from [artworkCacheProvider].
@Riverpod(keepAlive: true)
AlbumArtworkFinder albumArtworkFinder(Ref ref) => (albumId) async {
  final cache = await ref.read(artworkCacheProvider.future);
  return cache.find(albumId, ArtworkSize.large);
};

/// An album's artwork thumbnail as an image: the small one (256 px) for
/// sleeves up to a list row's, the large one (1024 px) for cards and
/// covers. The file may not exist (an album without artwork); screens show
/// it with `OffbeatArtwork`, which draws the placeholder then.
typedef AlbumArtworkImages = ImageProvider Function(
  MediaId albumId, {
  bool large,
});

/// How many times a scan changed each album's artwork in this app run
/// (BUG-017), by album id (`MediaId.value`); albums not changed are absent.
/// Part of [AlbumArtworkImage]'s key, so a cover stored by a later scan
/// shows without a restart.
@Riverpod(keepAlive: true)
class AlbumArtworkVersions extends _$AlbumArtworkVersions {
  @override
  Map<String, int> build() => const {};

  /// Raises the version of [albumIds] (a scan stored or removed their
  /// artwork).
  void bump(Iterable<String> albumIds) {
    if (albumIds.isEmpty) return;
    state = {...state, for (final id in albumIds) id: (state[id] ?? 0) + 1};
  }
}

/// [AlbumArtworkImages] from [artworkCacheProvider] and
/// [albumArtworkVersionsProvider]; null until the cache folder is known
/// (WI-030: Home's sleeves).
@Riverpod(keepAlive: true)
AlbumArtworkImages? albumArtworkImages(Ref ref) {
  final cache = ref.watch(artworkCacheProvider).value;
  if (cache == null) return null;
  final versions = ref.watch(albumArtworkVersionsProvider);
  return (albumId, {large = false}) => AlbumArtworkImage(
    cache.fileFor(albumId, large ? ArtworkSize.large : ArtworkSize.small),
    version: versions[albumId.value] ?? 0,
  );
}

// Library lists (S-13), in the chosen order.

@riverpod
Stream<List<PlaylistSummary>> libraryPlaylists(Ref ref, LibrarySort sort) =>
    ref.watch(libraryListingsProvider).playlists(sort);

@riverpod
Stream<List<Album>> libraryAlbums(Ref ref, LibrarySort sort) =>
    ref.watch(libraryListingsProvider).albums(sort);

@riverpod
Stream<List<Artist>> libraryArtists(Ref ref, LibrarySort sort) =>
    ref.watch(libraryListingsProvider).artists(sort);

@riverpod
Stream<List<Track>> librarySongs(Ref ref, LibrarySort sort) =>
    ref.watch(libraryListingsProvider).songs(sort);

@riverpod
Stream<List<Genre>> libraryGenres(Ref ref) =>
    ref.watch(libraryListingsProvider).genres();

/// Home "Recently added" (S-10).
@riverpod
Stream<List<Track>> recentlyAdded(Ref ref, {int limit = 20}) =>
    ref.watch(libraryListingsProvider).recentlyAdded(limit: limit);

/// Home's "Recently added" shelf (S-10, WI-030): the newest albums.
@riverpod
Stream<List<Album>> recentlyAddedAlbums(Ref ref, {int limit = 10}) =>
    ref.watch(libraryListingsProvider).recentlyAddedAlbums(limit: limit);

/// Home "Recently played" (S-10, WI-030): the tracks played last.
@riverpod
Stream<List<Track>> recentlyPlayed(Ref ref, {int limit = 20}) =>
    ref.watch(libraryListingsProvider).recentlyPlayed(limit: limit);

/// Home "Jump back in" (S-10, WI-055): the albums, artists, playlists and
/// Liked songs plays were started from last.
/// History (S-26, WI-045): the newest plays, each with its track.
@riverpod
Stream<List<PlayedTrack>> playHistory(Ref ref, {int limit = 500}) =>
    ref.watch(libraryListingsProvider).playHistory(limit: limit);

@riverpod
Stream<List<RecentSource>> recentSources(Ref ref, {int limit = 10}) =>
    ref.watch(libraryListingsProvider).recentSources(limit: limit);

/// Home "Jump back in" (S-10, WI-030): the albums played last, by plays
/// with no source (WI-055).
@riverpod
Stream<List<PlayedAlbum>> recentlyPlayedAlbums(Ref ref, {int limit = 10}) =>
    ref.watch(libraryListingsProvider).recentlyPlayedAlbums(limit: limit);

/// Home "Jump back in" (S-10, WI-030): when a liked song was last played,
/// by plays with no source (WI-055).
@riverpod
Stream<DateTime?> likedSongsLastPlayed(Ref ref) =>
    ref.watch(libraryListingsProvider).likedSongsLastPlayed();

/// Studio Home's daily mixes (S-10, WI-031): every track with its plays
/// before [before] (the start of the day).
@riverpod
Stream<List<TrackPlays>> trackPlays(Ref ref, {required DateTime before}) =>
    ref.watch(libraryListingsProvider).trackPlays(before: before);

/// Studio Home's stats teaser (S-10, WI-031): listening from [since] on.
@riverpod
Stream<ListeningSummary> listeningSince(Ref ref, DateTime since) =>
    ref.watch(libraryListingsProvider).listeningSince(since);

/// Listening stats and You's week (S-62, S-15; WI-048): every counted play
/// from [from] to [until] with its track.
@riverpod
Stream<List<ListenedPlay>> listenedPlays(
  Ref ref, {
  required DateTime from,
  required DateTime until,
}) =>
    ref.watch(libraryListingsProvider).listenedPlays(from: from, until: until);

/// The Library's Pinned row (S-13).
@riverpod
Stream<List<PinnedItem>> pinnedItems(Ref ref) =>
    ref.watch(pinRepositoryProvider).pinned();

/// Whether [target] is pinned ("Pin" / "Unpin" in options).
@riverpod
Stream<bool> isPinned(Ref ref, PinTarget target) =>
    ref.watch(pinRepositoryProvider).isPinned(target);

// Album (S-20).

@riverpod
Stream<Album?> album(Ref ref, MediaId id) =>
    ref.watch(collectionQueriesProvider).album(id);

@riverpod
Stream<List<Track>> albumTracks(Ref ref, MediaId albumId) =>
    ref.watch(collectionQueriesProvider).albumTracks(albumId);

// Artist (S-22).

@riverpod
Stream<Artist?> artist(Ref ref, MediaId id) =>
    ref.watch(collectionQueriesProvider).artist(id);

@riverpod
Stream<List<Album>> artistAlbums(Ref ref, MediaId artistId) =>
    ref.watch(collectionQueriesProvider).artistAlbums(artistId);

@riverpod
Stream<List<Track>> artistPopularTracks(
  Ref ref,
  MediaId artistId, {
  int limit = 5,
}) => ref
    .watch(collectionQueriesProvider)
    .artistPopularTracks(artistId, limit: limit);

@riverpod
Stream<List<Track>> artistTracks(Ref ref, MediaId artistId) =>
    ref.watch(collectionQueriesProvider).artistTracks(artistId);

// Genre (S-23).

@riverpod
Stream<List<Track>> genreTracks(Ref ref, String genre) =>
    ref.watch(collectionQueriesProvider).genreTracks(genre);

@riverpod
Stream<List<Track>> genrePopularTracks(
  Ref ref,
  String genre, {
  int limit = 5,
}) => ref
    .watch(collectionQueriesProvider)
    .genrePopularTracks(genre, limit: limit);

@riverpod
Stream<List<Album>> genreNewAlbums(Ref ref, String genre, {int limit = 10}) =>
    ref.watch(collectionQueriesProvider).genreNewAlbums(genre, limit: limit);

@riverpod
Stream<List<Artist>> genreArtists(Ref ref, String genre) =>
    ref.watch(collectionQueriesProvider).genreArtists(genre);

/// WI-045: a group of genres together (S-23 shows a mood as its genres).
@riverpod
Stream<List<Track>> genreGroupPopularTracks(
  Ref ref,
  GenreGroup genres, {
  int limit = 5,
}) => ref
    .watch(collectionQueriesProvider)
    .genreGroupPopularTracks(genres, limit: limit);

@riverpod
Stream<List<Album>> genreGroupNewAlbums(
  Ref ref,
  GenreGroup genres, {
  int limit = 10,
}) => ref
    .watch(collectionQueriesProvider)
    .genreGroupNewAlbums(genres, limit: limit);

@riverpod
Stream<List<Artist>> genreGroupArtists(Ref ref, GenreGroup genres) =>
    ref.watch(collectionQueriesProvider).genreGroupArtists(genres);

// Folders (S-24).

@riverpod
Stream<List<FolderRoot>> folderRoots(Ref ref) =>
    ref.watch(folderTreeProvider).roots();

@riverpod
Stream<FolderContents?> folderContents(Ref ref, String path) =>
    ref.watch(folderTreeProvider).contents(path);

/// What the library's files take on the phone, in bytes: the scanned sizes
/// added up (a file without one counts 0). Settings' Storage (WI-039).
@riverpod
Stream<int> librarySizeBytes(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final total = db.tracks.sizeBytes.sum();
  return (db.selectOnly(
    db.tracks,
  )..addColumns([total])).watchSingle().map((row) => row.read(total) ?? 0);
}
