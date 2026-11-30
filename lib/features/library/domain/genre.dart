/// A genre from the files' tags (S-23, WI-045).
///
/// Genres are keyed by [name]: the `MediaStore` `GENRE` column is text and
/// has no row id of its own on every Android version, and the name is stable
/// across rescans.
final class Genre {
  const Genre({required this.name, required this.trackCount})
    : assert(trackCount >= 0);

  final String name;
  final int trackCount;

  @override
  bool operator ==(Object other) =>
      other is Genre && other.name == name && other.trackCount == trackCount;

  @override
  int get hashCode => Object.hash(name, trackCount);

  @override
  String toString() => 'Genre("$name", $trackCount)';
}
