import '../../library/domain/media_id.dart';
import 'play_source.dart';

/// One counted play of a track (S-26 history, S-62 stats). WI-025 records a
/// play once 30 s or half the track has been heard, whichever comes first.
final class PlayEvent {
  const PlayEvent({
    required this.id,
    required this.trackId,
    required this.playedAt,
    required this.listened,
    this.source = PlaySource.other,
  });

  /// Database id.
  final int id;
  final MediaId trackId;

  /// When playback of the track started.
  final DateTime playedAt;

  /// How much of the track was heard (for listening minutes).
  final Duration listened;

  /// Where the play's queue was started from (WI-055); [PlaySource.other]
  /// for plays recorded before sources existed.
  final PlaySource source;

  @override
  bool operator ==(Object other) =>
      other is PlayEvent &&
      other.id == id &&
      other.trackId == trackId &&
      other.playedAt == playedAt &&
      other.listened == listened &&
      other.source == source;

  @override
  int get hashCode => Object.hash(id, trackId, playedAt, listened, source);

  @override
  String toString() => 'PlayEvent($id, $trackId at $playedAt)';
}
