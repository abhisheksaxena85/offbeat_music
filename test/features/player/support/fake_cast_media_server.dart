import 'package:offbeat_music/features/player/domain/cast_media_server.dart';

/// A [CastMediaServer] for tests (WI-062): serves every entry at
/// `http://phone/<token>/<key>` unless its source is in [notCastable];
/// counts starts and stops; [running] says whether it serves now.
final class FakeCastMediaServer implements CastMediaServer {
  /// Sources the "receiver" cannot play (e.g. ALAC files).
  final Set<Uri> notCastable = {};

  /// Thrown by [start] when set (e.g. no Wi-Fi).
  Object? startError;

  bool running = false;
  int starts = 0;
  int stops = 0;
  int _token = 0;

  /// What the last [serve] call was given.
  List<CastMediaEntry> served = const [];

  @override
  Future<void> start() async {
    final error = startError;
    if (error != null) throw error;
    if (running) return;
    running = true;
    starts++;
    _token++;
  }

  /// The URL [key] is served at in the current session.
  Uri urlOf(String key) => Uri.parse('http://phone/t$_token/$key');

  @override
  Future<Map<String, CastServedMedia>> serve(
    List<CastMediaEntry> entries,
  ) async {
    if (!running) throw StateError('not running');
    served = List.unmodifiable(entries);
    return {
      for (final entry in entries)
        entry.key: notCastable.contains(entry.source)
            ? CastServedMedia(
                key: entry.key,
                contentType: 'audio/mp4',
                castable: false,
              )
            : CastServedMedia(
                key: entry.key,
                contentType: entry.kind == CastMediaKind.image
                    ? 'image/jpeg'
                    : 'audio/mpeg',
                castable: true,
                url: urlOf(entry.key),
              ),
    };
  }

  @override
  Future<void> stop() async {
    if (!running) return;
    running = false;
    stops++;
  }
}
