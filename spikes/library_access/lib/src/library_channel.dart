// WI-019 spike (throwaway). Dart side of the `offbeat.spike/library` method
// channel. Never imported by the main app's `lib/`.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One row from the platform's music library.
@immutable
class SpikeTrack {
  const SpikeTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.uri,
  });

  /// Reads one row as the platform channel sends it. Missing text falls back
  /// to an empty string; a missing duration to zero.
  factory SpikeTrack.fromMap(Map<Object?, Object?> map) => SpikeTrack(
    id: (map['id'] as num).toInt(),
    title: (map['title'] as String?) ?? '',
    artist: (map['artist'] as String?) ?? '',
    album: (map['album'] as String?) ?? '',
    duration: Duration(milliseconds: (map['durationMs'] as num?)?.toInt() ?? 0),
    uri: (map['uri'] as String?) ?? '',
  );

  final int id;
  final String title;
  final String artist;
  final String album;
  final Duration duration;

  /// `content://` on Android, `ipod-library://` on iOS.
  final String uri;

  /// `m:ss`, or `h:mm:ss` from one hour.
  String get durationLabel => formatDuration(duration);
}

/// `m:ss`, or `h:mm:ss` from one hour.
String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
  }
  return '$minutes:$seconds';
}

/// The answer to one library query.
@immutable
class LibraryQuery {
  const LibraryQuery({
    required this.total,
    required this.elapsedMs,
    required this.tracks,
    this.skipped = 0,
  });

  factory LibraryQuery.fromMap(Map<Object?, Object?> map) => LibraryQuery(
    total: (map['total'] as num).toInt(),
    skipped: (map['skipped'] as num?)?.toInt() ?? 0,
    elapsedMs: (map['elapsedMs'] as num).toDouble(),
    tracks: [
      for (final row in map['tracks'] as List<Object?>)
        SpikeTrack.fromMap(row! as Map<Object?, Object?>),
    ],
  );

  /// Rows the platform found (before the limit).
  final int total;

  /// iOS: items left out because they have no `assetURL` (DRM-protected or
  /// not downloaded). Android never sends it, so zero.
  final int skipped;

  /// Time spent in the native query and cursor walk, in milliseconds.
  final double elapsedMs;

  final List<SpikeTrack> tracks;
}

/// Embedded artwork for one track, or no bytes when the file has none.
@immutable
class SpikeArtwork {
  const SpikeArtwork({required this.bytes, required this.elapsedMs});

  factory SpikeArtwork.fromMap(Map<Object?, Object?> map) => SpikeArtwork(
    bytes: map['bytes'] as Uint8List?,
    elapsedMs: (map['elapsedMs'] as num).toDouble(),
  );

  final Uint8List? bytes;
  final double elapsedMs;
}

/// Calls into the native side.
class LibraryChannel {
  const LibraryChannel([
    this._channel = const MethodChannel('offbeat.spike/library'),
  ]);

  final MethodChannel _channel;

  /// OS, device and the permission the platform asks for.
  Future<Map<String, String>> platformInfo() async {
    final map = await _channel.invokeMapMethod<String, String>('platformInfo');
    return map ?? const {};
  }

  /// Shows the system permission prompt if needed; true when granted.
  Future<bool> requestAccess() async =>
      await _channel.invokeMethod<bool>('requestAccess') ?? false;

  /// The first [limit] music rows, sorted by title.
  Future<LibraryQuery> queryTracks({int limit = 50}) async {
    final map = await _channel.invokeMapMethod<Object?, Object?>(
      'queryTracks',
      {'limit': limit},
    );
    return LibraryQuery.fromMap(map!);
  }

  /// Embedded artwork of track [id].
  Future<SpikeArtwork> artwork(int id) async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('artwork', {
      'id': id,
    });
    return SpikeArtwork.fromMap(map!);
  }
}
