import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/media_id.dart';
import 'music_source.dart';

/// Album artwork thumbnails in the app support folder (WI-022): one file per
/// album and [ArtworkSize], filled by `LibraryScanner` from
/// [SourceTracks.albumArtwork].
///
/// Layout: `<root>/small/<album>` and `<root>/large/<album>`, where `<album>`
/// is the album's [MediaId] with every character other than letters, digits,
/// `.`, `_` and `-` turned into `_` (`ms:30` → `ms_30`). The files hold the
/// encoded image as the source gave it (JPEG or PNG; image decoders read the
/// format from the bytes), so they have no extension.
///
/// Keyed by album, as `Track.artworkPath` documents ("null means the album's
/// artwork from the source"): the tracks of an album share one picture, so a
/// library keeps one pair of files per album rather than per track.
class ArtworkCache {
  ArtworkCache(this.root);

  /// The cache in `<app support>/artwork`.
  static Future<ArtworkCache> inAppSupport() async {
    final support = await getApplicationSupportDirectory();
    return ArtworkCache(Directory('${support.path}/$folderName'));
  }

  /// Name of the cache folder inside the app support folder.
  static const String folderName = 'artwork';

  final Directory root;

  /// Where the [size] thumbnail of the album [albumId] is kept (whether or
  /// not it exists).
  File fileFor(MediaId albumId, ArtworkSize size) =>
      File('${root.path}/${size.name}/${_key(albumId)}');

  /// The [size] thumbnail of [albumId], or null when the album has none.
  Future<File?> find(MediaId albumId, ArtworkSize size) async {
    final file = fileFor(albumId, size);
    return await file.exists() ? file : null;
  }

  /// Keeps [artwork] as the album's thumbnails, replacing older ones. Each
  /// file is written beside its place and then renamed over it, so a reader
  /// never sees half a file.
  Future<void> put(MediaId albumId, SourceArtwork artwork) async {
    for (final size in ArtworkSize.values) {
      final file = fileFor(albumId, size);
      await file.parent.create(recursive: true);
      final part = File('${file.path}.part');
      await part.writeAsBytes(artwork.bytesFor(size), flush: true);
      await part.rename(file.path);
    }
  }

  /// Gives the album [to] the thumbnails of the album [from] (ADR-010: an
  /// album made by tag edits shows its first song's album artwork), or
  /// none when [from] has none. Written like [put].
  Future<void> copy(MediaId from, MediaId to) async {
    for (final size in ArtworkSize.values) {
      final source = fileFor(from, size);
      final target = fileFor(to, size);
      if (!await source.exists()) {
        if (await target.exists()) await target.delete();
        continue;
      }
      await target.parent.create(recursive: true);
      final part = File('${target.path}.part');
      await source.copy(part.path);
      await part.rename(target.path);
    }
  }

  /// Removes the thumbnails of [albumIds]; albums without any are ignored.
  Future<void> remove(Iterable<MediaId> albumIds) async {
    for (final albumId in albumIds) {
      for (final size in ArtworkSize.values) {
        final file = fileFor(albumId, size);
        if (await file.exists()) await file.delete();
      }
    }
  }

  /// Bytes the files in the cache take (WI-039, Settings' Storage); 0 when
  /// the folder does not exist.
  Future<int> sizeBytes() async {
    if (!await root.exists()) return 0;
    var total = 0;
    await for (final entity in root.list(recursive: true)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } on FileSystemException {
          // Removed meanwhile.
        }
      }
    }
    return total;
  }

  /// Empties the cache (WI-039, Settings' "Clear cache").
  Future<void> clear() async {
    if (await root.exists()) await root.delete(recursive: true);
  }

  static final RegExp _unsafe = RegExp(r'[^A-Za-z0-9._-]');

  static String _key(MediaId albumId) => albumId.value.replaceAll(_unsafe, '_');
}
