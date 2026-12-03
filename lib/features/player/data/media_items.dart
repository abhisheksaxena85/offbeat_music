import 'dart:io';

import 'package:audio_service/audio_service.dart';

import '../../library/domain/replay_gain.dart';
import '../../library/domain/track.dart';
import '../domain/crossfade.dart';

/// How the app's queue items carry what the engine plays (WI-024).
///
/// `MediaItem.id` is the track's `MediaId` value (`ms:<id>`); the audio
/// itself is read from the URI stored under [uriKey] in `MediaItem.extras`
/// (the track's `content://` URI on Android).
abstract final class OffbeatMediaItems {
  /// Key of the playable URI in `MediaItem.extras`.
  static const uriKey = 'uri';

  /// Key in `MediaItem.extras` of what the artwork is (WI-025): the album's
  /// `MediaId` when the item shows the album's picture, else `file:` and
  /// the path of the track's own picture. Items with the same value show the
  /// same artwork, so the accent palette is computed once for them (per
  /// album).
  static const artworkIdKey = 'artworkId';

  /// Keys in `MediaItem.extras` of the track's ReplayGain values (WI-042),
  /// present only when the track has them (numbers, dB and linear peak).
  static const trackGainKey = 'rgTrackGain';
  static const trackPeakKey = 'rgTrackPeak';
  static const albumGainKey = 'rgAlbumGain';
  static const albumPeakKey = 'rgAlbumPeak';

  /// Keys in `MediaItem.extras` of the track's album `MediaId` and its disc
  /// and track numbers (WI-043: consecutive album tracks play gaplessly
  /// instead of crossfading, [albumPlaceOf]); the numbers only when tagged.
  static const albumIdKey = 'albumId';
  static const discNumberKey = 'discNumber';
  static const trackNumberKey = 'trackNumber';

  /// The queue item for [track]: title, artist, album, genre and length as
  /// the notification, lock screen and headset controls show them (S-70),
  /// and the artwork as a local file; the extras carry the playable URI,
  /// the artwork id, the track's ReplayGain values and its album place.
  ///
  /// Artwork: the picture chosen in the tag editor (`Track.artworkPath`),
  /// else [albumArtwork], the album's large cached thumbnail (1024 px,
  /// `ArtworkCache`, which the caller looks up); none when neither is given.
  /// Only `file:` URIs are used, so audio_service never fetches anything
  /// from the network.
  ///
  /// A song without an artist tag (stored blank, WI-022) shows
  /// [unknownArtist], "Unknown artist" in the phone's language (BUG-010),
  /// as every screen does (`displayArtist`); the library keeps it blank.
  static MediaItem fromTrack(
    Track track, {
    File? albumArtwork,
    String unknownArtist = '',
  }) {
    final chosen = track.artworkPath;
    final artwork = chosen != null && chosen.isNotEmpty
        ? chosen
        : albumArtwork?.path;
    return MediaItem(
      id: track.id.value,
      title: track.title,
      artist: track.artist.trim().isEmpty ? unknownArtist : track.artist,
      album: track.album,
      genre: track.genre,
      duration: track.duration,
      artUri: artwork == null || artwork.isEmpty ? null : Uri.file(artwork),
      extras: {
        uriKey: track.uri,
        if (artwork != null && artwork.isNotEmpty)
          artworkIdKey: artwork == chosen
              ? 'file:$artwork'
              : track.albumId.value,
        trackGainKey: ?track.replayGain.trackGainDb,
        trackPeakKey: ?track.replayGain.trackPeak,
        albumGainKey: ?track.replayGain.albumGainDb,
        albumPeakKey: ?track.replayGain.albumPeak,
        albumIdKey: track.albumId.value,
        discNumberKey: ?track.discNumber,
        trackNumberKey: ?track.trackNumber,
      },
    );
  }

  /// The artwork [item] shows: an id that is the same for every item with
  /// the same picture (the album's for album artwork, see [artworkIdKey];
  /// the artwork URI for items built elsewhere) and the local file. Null
  /// when [item] is null or has no artwork.
  static ({String id, Uri uri})? artworkOf(MediaItem? item) {
    final uri = item?.artUri;
    if (uri == null) return null;
    final id = item?.extras?[artworkIdKey];
    return (id: id is String && id.isNotEmpty ? id : uri.toString(), uri: uri);
  }

  /// The ReplayGain values [item] carries ([ReplayGain.none] for none, or
  /// for an item built elsewhere).
  static ReplayGain replayGainOf(MediaItem? item) {
    final extras = item?.extras;
    if (extras == null) return ReplayGain.none;
    double? number(String key) => switch (extras[key]) {
      final num value => value.toDouble(),
      _ => null,
    };
    final gain = ReplayGain(
      trackGainDb: number(trackGainKey),
      trackPeak: number(trackPeakKey),
      albumGainDb: number(albumGainKey),
      albumPeak: number(albumPeakKey),
    );
    return gain == ReplayGain.none ? ReplayGain.none : gain;
  }

  /// Where [item] sits in its album; null when it carries no album id or
  /// track number (an untagged track, or an item built elsewhere).
  static AlbumPlace? albumPlaceOf(MediaItem? item) {
    final extras = item?.extras;
    if (extras == null) return null;
    final album = extras[albumIdKey];
    final track = extras[trackNumberKey];
    final disc = extras[discNumberKey];
    if (album is! String || album.isEmpty || track is! int) return null;
    return (album: album, disc: disc is int ? disc : null, track: track);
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
