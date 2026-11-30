import '../../library/domain/media_id.dart';

/// One track at one place in a playlist. A track may appear more than once,
/// so an entry has its own [id].
final class PlaylistEntry {
  const PlaylistEntry({
    required this.id,
    required this.playlistId,
    required this.trackId,
    required this.position,
    required this.addedAt,
  }) : assert(position >= 0);

  /// Database id of this entry.
  final int id;
  final int playlistId;
  final MediaId trackId;

  /// Zero-based place in the playlist; entries of one playlist have the
  /// positions 0…n-1 without gaps.
  final int position;
  final DateTime addedAt;

  @override
  bool operator ==(Object other) =>
      other is PlaylistEntry &&
      other.id == id &&
      other.playlistId == playlistId &&
      other.trackId == trackId &&
      other.position == position &&
      other.addedAt == addedAt;

  @override
  int get hashCode => Object.hash(id, playlistId, trackId, position, addedAt);

  @override
  String toString() =>
      'PlaylistEntry($id, playlist $playlistId #$position: $trackId)';
}
