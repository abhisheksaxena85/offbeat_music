import '../../playlists/domain/playlist.dart';

/// A playlist as the Library lists it ("Playlist, 24 songs").
final class PlaylistSummary {
  const PlaylistSummary({required this.playlist, this.trackCount})
    : assert(trackCount == null || trackCount >= 0);

  final Playlist playlist;

  /// Entries in the playlist; null for a smart playlist, whose songs come
  /// from its rules (counted by WI-047).
  final int? trackCount;

  @override
  bool operator ==(Object other) =>
      other is PlaylistSummary &&
      other.playlist == playlist &&
      other.trackCount == trackCount;

  @override
  int get hashCode => Object.hash(playlist, trackCount);

  @override
  String toString() => 'PlaylistSummary($playlist, $trackCount)';
}
