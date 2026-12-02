import 'dart:io';

import 'package:flutter/widgets.dart';

import '../../domain/media_id.dart';
import '../../domain/track.dart';

/// A song's sleeve (WI-046): the picture chosen for it in the tag editor
/// (S-53, `Track.artworkPath`), else its album's artwork from
/// [albumArtwork] (null: the placeholder). Song rows, search hits, History,
/// Track options and Track info show it; album cards keep the album's.
ImageProvider? songArtwork(
  Track track,
  ImageProvider? Function(MediaId albumId) albumArtwork,
) {
  final chosen = track.artworkPath;
  return chosen != null && chosen.isNotEmpty
      ? FileImage(File(chosen))
      : albumArtwork(track.albumId);
}
