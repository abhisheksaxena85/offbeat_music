import 'media_id.dart';

/// An album in the library (S-20, Library list, shelves).
final class Album {
  const Album({
    required this.id,
    required this.title,
    required this.artist,
    required this.artistId,
    required this.trackCount,
    this.year,
  }) : assert(trackCount >= 0);

  final MediaId id;
  final String title;

  /// Album artist shown under the title.
  final String artist;
  final MediaId artistId;
  final int? year;
  final int trackCount;

  @override
  bool operator ==(Object other) =>
      other is Album &&
      other.id == id &&
      other.title == title &&
      other.artist == artist &&
      other.artistId == artistId &&
      other.year == year &&
      other.trackCount == trackCount;

  @override
  int get hashCode =>
      Object.hash(id, title, artist, artistId, year, trackCount);

  @override
  String toString() => 'Album($id, "$title" by $artist)';
}
