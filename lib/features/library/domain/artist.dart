import 'media_id.dart';

/// An artist in the library (S-22, Library list).
final class Artist {
  const Artist({
    required this.id,
    required this.name,
    required this.albumCount,
    required this.trackCount,
  }) : assert(albumCount >= 0),
       assert(trackCount >= 0);

  final MediaId id;
  final String name;
  final int albumCount;
  final int trackCount;

  @override
  bool operator ==(Object other) =>
      other is Artist &&
      other.id == id &&
      other.name == name &&
      other.albumCount == albumCount &&
      other.trackCount == trackCount;

  @override
  int get hashCode => Object.hash(id, name, albumCount, trackCount);

  @override
  String toString() => 'Artist($id, "$name")';
}
