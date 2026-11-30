import 'dart:io';

import 'package:audio_service/audio_service.dart';

import '../../library/domain/track.dart';

/// How the app's queue items carry what the engine plays (WI-024).
///
/// `MediaItem.id` is the track's `MediaId` value (`ms:<id>`); the audio
/// itself is read from the URI stored under [uriKey] in `MediaItem.extras`
/// (the track's `content://` URI on Android).
abstract final class OffbeatMediaItems {
  /// Key of the playable URI in `MediaItem.extras`.
  static const uriKey = 'uri';

  /// The queue item for [track]: title, artist, album, genre and length as
  /// the notification, lock screen and headset controls show them (S-70),
  /// and the artwork as a local file.
  ///
  /// Artwork: the picture chosen in the tag editor (`Track.artworkPath`),
  /// else [albumArtwork], the album's large cached thumbnail (1024 px,
  /// `ArtworkCache`, which the caller looks up); none when neither is given.
  /// Only `file:` URIs are used, so audio_service never fetches anything
  /// from the network.
  static MediaItem fromTrack(Track track, {File? albumArtwork}) {
    final chosen = track.artworkPath;
    final artwork = chosen != null && chosen.isNotEmpty
        ? chosen
        : albumArtwork?.path;
    return MediaItem(
      id: track.id.value,
      title: track.title,
      artist: track.artist,
      album: track.album,
      genre: track.genre,
      duration: track.duration,
      artUri: artwork == null || artwork.isEmpty ? null : Uri.file(artwork),
      extras: {uriKey: track.uri},
    );
  }

  /// The URI the engine plays for [item].
  ///
  /// Throws an [ArgumentError] when [item] has no URI under [uriKey].
  static Uri sourceOf(MediaItem item) {
    final value = item.extras?[uriKey];
    if (value is! String || value.isEmpty) {
      throw ArgumentError.value(
        item.id,
        'item',
        'has no "$uriKey" in its extras',
      );
    }
    return Uri.parse(value);
  }
}
