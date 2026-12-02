import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../../library/data/library_providers.dart';
import '../../library/domain/media_id.dart';
import '../../library/domain/track.dart';
import '../../library/domain/track_repository.dart';
import '../domain/like.dart';
import '../domain/like_repository.dart';
import '../domain/playlist.dart';
import '../domain/playlist_entry.dart';
import '../domain/playlist_repository.dart';
import 'drift_like_repository.dart';
import 'drift_playlist_repository.dart';

part 'like_providers.g.dart';

// Likes and the "Liked songs" playlist (WI-025). "Liked songs" is not a
// stored playlist: it is every liked track, newest like first. WI-035: the
// app playlists the Playlist screen (S-21) reads, watched, and the covers
// chosen for them (S-63).

@Riverpod(keepAlive: true)
LikeRepository likeRepository(Ref ref) =>
    DriftLikeRepository(ref.watch(appDatabaseProvider));

/// Whether the track [trackId] is liked (the heart on rows and Now Playing).
@riverpod
Stream<bool> isLiked(Ref ref, MediaId trackId) =>
    ref.watch(likeRepositoryProvider).watchIsLiked(trackId);

/// The "Liked songs" playlist: the liked tracks still in the library, newest
/// like first. A like stays when its track leaves the library (user data is
/// kept, WI-020) and shows again when a scan finds the track.
@riverpod
Stream<List<Track>> likedSongs(Ref ref) {
  final tracks = ref.watch(trackRepositoryProvider);
  return ref.watch(likeRepositoryProvider).watchAll().asyncMap((likes) async {
    final found = await Future.wait([
      for (final like in likes) tracks.byId(like.trackId),
    ]);
    return [for (final track in found) ?track];
  });
}

/// Likes and unlikes tracks.
final class LikeControls {
  LikeControls(this._likes, {this._clock = DateTime.now});

  final LikeRepository _likes;
  final DateTime Function() _clock;

  Future<void> like(MediaId trackId) =>
      _likes.save(Like(trackId: trackId, likedAt: _clock()));

  Future<void> unlike(MediaId trackId) => _likes.delete(trackId);

  /// Likes [trackId] when it is not liked, else unlikes it; returns whether
  /// it is liked now.
  Future<bool> toggle(MediaId trackId) async {
    if (await _likes.forTrack(trackId) != null) {
      await unlike(trackId);
      return false;
    }
    await like(trackId);
    return true;
  }
}

@Riverpod(keepAlive: true)
LikeControls likeControls(Ref ref) =>
    LikeControls(ref.watch(likeRepositoryProvider));

@Riverpod(keepAlive: true)
PlaylistRepository playlistRepository(Ref ref) =>
    DriftPlaylistRepository(ref.watch(appDatabaseProvider));

/// The app playlist [playlistId]; null when there is none (WI-035).
@riverpod
Stream<Playlist?> appPlaylist(Ref ref, int playlistId) =>
    ref.watch(playlistRepositoryProvider).watchById(playlistId);

/// The tracks of the app playlist [playlistId] in its order, each with its
/// entry ([watchPlaylistTracks]).
@riverpod
Stream<List<PlaylistTrack>> appPlaylistTracks(Ref ref, int playlistId) =>
    watchPlaylistTracks(
      ref.watch(playlistRepositoryProvider),
      ref.watch(trackRepositoryProvider),
      playlistId,
    );

/// The entries of [playlistId] in order with their tracks; an entry whose
/// track is no longer in the library is left out (it stays stored, like a
/// like, and shows again when a scan finds the track). Updates when the
/// entries change.
Stream<List<PlaylistTrack>> watchPlaylistTracks(
  PlaylistRepository playlists,
  TrackRepository tracks,
  int playlistId,
) => playlists.watchEntries(playlistId).asyncMap((entries) async {
  final found = await Future.wait([
    for (final entry in entries) tracks.byId(entry.trackId),
  ]);
  return [
    for (final (i, track) in found.indexed)
      if (track != null) PlaylistTrack(entry: entries[i], track: track),
  ];
});

/// The pictures chosen as playlist covers (S-63, WI-035): each is copied
/// into `<app support>/playlist_covers/`, so the cover stays when the
/// picked file goes (the picker's copy is temporary).
final class PlaylistCoverStore {
  PlaylistCoverStore(
    this._root, {
    this._clock = DateTime.now,
    this.folder = folderName,
  });

  /// The folder the covers folder goes in (the app support folder).
  final Future<Directory> Function() _root;
  final DateTime Function() _clock;

  /// The playlist covers' folder.
  static const String folderName = 'playlist_covers';

  /// The folder this store keeps its pictures in, inside the root: the
  /// playlist covers' by default; the tag editor's chosen artwork keeps its
  /// own (WI-046, `TagEdits`).
  final String folder;

  Future<Directory> _folder() async =>
      Directory('${(await _root()).path}/$folder');

  /// Copies the picture at [sourcePath] into the covers folder under a new
  /// name (its extension kept) and returns the copy's path.
  Future<String> keep(String sourcePath) async {
    final folder = await _folder();
    await folder.create(recursive: true);
    final name = sourcePath.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final extension = dot > 0 ? name.substring(dot).toLowerCase() : '.jpg';
    final target =
        '${folder.path}/${_clock().microsecondsSinceEpoch}$extension';
    await File(sourcePath).copy(target);
    return target;
  }

  /// Deletes the cover at [path] when it is one of this store's; anything
  /// else (null, a file elsewhere, one already gone) is left alone.
  Future<void> discard(String? path) async {
    if (path == null) return;
    final folder = await _folder();
    if (!path.startsWith('${folder.path}/')) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}

@Riverpod(keepAlive: true)
PlaylistCoverStore playlistCoverStore(Ref ref) =>
    PlaylistCoverStore(getApplicationSupportDirectory);
