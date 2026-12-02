import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../../playlists/data/like_providers.dart';
import '../domain/media_id.dart';
import '../domain/tag_override.dart';
import '../domain/track.dart';
import '../domain/track_repository.dart';
import 'library_providers.dart';
import 'source/library_collections_sync.dart';

part 'tag_edits.g.dart';

/// Saves and resets the tag edits of the tag editor (S-53, WI-046) and
/// keeps everything that shows them in step: the override (ADR-005; search
/// follows through the `tag_overrides` triggers, lists through their
/// watched queries), the albums and artists (ADR-010,
/// [LibraryCollectionsSync]) and the chosen artwork's file.
final class TagEdits {
  TagEdits(this._tracks, this._collections, this._pictures);

  final TrackRepository _tracks;
  final LibraryCollectionsSync _collections;
  final PlaylistCoverStore _pictures;

  /// Folder (in the app support folder) of the pictures chosen as artwork.
  static const String artworkFolderName = 'track_artwork';

  /// Stores [edits] as the song's override, replacing the one it had (an
  /// empty [edits] removes it). [pickedArtwork], when given, is a picture
  /// just picked: it is copied into the app's own folder and becomes the
  /// song's artwork (replacing `edits.artworkPath`). A chosen picture no
  /// longer used is deleted. Returns the song as it now reads, or null when
  /// it is no longer in the library.
  Future<Track?> save(TagOverride edits, {String? pickedArtwork}) async {
    final previous = await _tracks.overrideFor(edits.trackId);
    var override = edits;
    if (pickedArtwork != null) {
      override = TagOverride(
        trackId: edits.trackId,
        updatedAt: edits.updatedAt,
        title: edits.title,
        artist: edits.artist,
        album: edits.album,
        year: edits.year,
        trackNumber: edits.trackNumber,
        artworkPath: await _pictures.keep(pickedArtwork),
      );
    }
    if (override.isEmpty) {
      await _tracks.deleteOverride(override.trackId);
    } else {
      await _tracks.saveOverride(override);
    }
    if (previous?.artworkPath != override.artworkPath) {
      await _pictures.discard(previous?.artworkPath);
    }
    await _collections.rebuild();
    return _tracks.byId(override.trackId);
  }

  /// "Reset to file tags": removes the song's override and its chosen
  /// picture. Returns the song as it now reads, or null when it is no
  /// longer in the library.
  Future<Track?> reset(MediaId trackId) async {
    final previous = await _tracks.overrideFor(trackId);
    await _tracks.deleteOverride(trackId);
    await _pictures.discard(previous?.artworkPath);
    await _collections.rebuild();
    return _tracks.byId(trackId);
  }
}

/// Where the tag editor keeps the pictures chosen as a song's artwork
/// (`<app support>/track_artwork/`).
@Riverpod(keepAlive: true)
PlaylistCoverStore trackArtworkStore(Ref ref) => PlaylistCoverStore(
  getApplicationSupportDirectory,
  folder: TagEdits.artworkFolderName,
);

@riverpod
TagEdits tagEdits(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  // Taken now: the page reads this provider once, so its ref is gone by the
  // time a save rebuilds the collections.
  final artwork = ref.watch(artworkCacheProvider.future);
  return TagEdits(
    ref.watch(trackRepositoryProvider),
    LibraryCollectionsSync(db, () => artwork),
    ref.watch(trackArtworkStoreProvider),
  );
}
