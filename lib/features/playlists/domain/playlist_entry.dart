import '../../library/domain/media_id.dart';
import '../../library/domain/track.dart';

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

/// A playlist entry with its track as the library has it now (S-21,
/// WI-035). Entries whose track is no longer in the library have none.
final class PlaylistTrack {
  const PlaylistTrack({required this.entry, required this.track});

  final PlaylistEntry entry;
  final Track track;

  @override
  bool operator ==(Object other) =>
      other is PlaylistTrack && other.entry == entry && other.track == track;

  @override
  int get hashCode => Object.hash(entry, track);

  @override
  String toString() => 'PlaylistTrack(${entry.id}: ${track.title})';
}
