import '../../library/domain/media_id.dart';

/// One counted play of a track (S-26 history, S-62 stats). WI-025 records a
/// play once 30 s or half the track has been heard, whichever comes first.
final class PlayEvent {
  const PlayEvent({
    required this.id,
    required this.trackId,
    required this.playedAt,
    required this.listened,
  });

  /// Database id.
  final int id;
  final MediaId trackId;

  /// When playback of the track started.
  final DateTime playedAt;

  /// How much of the track was heard (for listening minutes).
  final Duration listened;

  @override
  bool operator ==(Object other) =>
      other is PlayEvent &&
      other.id == id &&
      other.trackId == trackId &&
      other.playedAt == playedAt &&
      other.listened == listened;

  @override
  int get hashCode => Object.hash(id, trackId, playedAt, listened);

  @override
  String toString() => 'PlayEvent($id, $trackId at $playedAt)';
}
