/// A playlist made in the app (S-21, S-63). Its tracks are
/// `PlaylistEntry` rows ordered by position; a smart playlist's tracks come
/// from its `SmartPlaylistRule` instead.
///
/// "Liked songs" is not stored as a playlist; it is built from likes.
final class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.coverPath,
    this.isSmart = false,
  }) : assert(name != '');

  /// Database id; stable for the life of the playlist.
  final int id;
  final String name;
  final String? description;

  /// Cover image chosen in S-63; null shows the sleeves of the first tracks.
  final String? coverPath;

  /// Built from rules (S-52) and marked as smart in lists.
  final bool isSmart;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is Playlist &&
      other.id == id &&
      other.name == name &&
      other.description == description &&
      other.coverPath == coverPath &&
      other.isSmart == isSmart &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    coverPath,
    isSmart,
    createdAt,
    updatedAt,
  );

  @override
  String toString() => 'Playlist($id, "$name"${isSmart ? ', smart' : ''})';
}
