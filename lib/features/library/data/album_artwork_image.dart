import 'package:flutter/foundation.dart' show objectRuntimeType;
import 'package:flutter/painting.dart';

/// An album's cached artwork thumbnail (`ArtworkCache.fileFor`) with the
/// album's artwork [version] in its image-cache key (BUG-017).
///
/// The thumbnail lives at a fixed path, so a plain [FileImage] keeps one
/// image-cache entry per path: once a load has failed (no file yet) or
/// decoded an older cover, a screen showing the album never loads the file
/// again, even after a scan stores a new one; neither does an `Image`
/// already on screen, whose provider stays equal. A scan that stores or
/// removes an album's artwork raises its version (`AlbumArtworkVersions`),
/// which gives a new key: screens load the new file without a restart.
class AlbumArtworkImage extends FileImage {
  const AlbumArtworkImage(super.file, {this.version = 0});

  /// Raised each time a scan changed the album's artwork in this app run.
  final int version;

  @override
  bool operator ==(Object other) =>
      other is AlbumArtworkImage &&
      other.file.path == file.path &&
      other.scale == scale &&
      other.version == version;

  @override
  int get hashCode => Object.hash(file.path, scale, version);

  @override
  String toString() =>
      '${objectRuntimeType(this, 'AlbumArtworkImage')}'
      '("${file.path}", scale: $scale, version: $version)';
}
