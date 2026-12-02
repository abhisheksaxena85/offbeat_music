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

/// Several genre tags shown together (S-23, WI-045): one genre, or a mood's
/// genres (Studio Home's mood chips). [names] are the exact tags, sorted
/// and without repeats, so two groups of the same tags are equal (a
/// provider family argument).
final class GenreGroup {
  GenreGroup(Iterable<String> names)
    : names = List.unmodifiable({...names}.toList()..sort());

  /// One genre.
  GenreGroup.single(String name) : this([name]);

  final List<String> names;

  bool get isEmpty => names.isEmpty;

  @override
  bool operator ==(Object other) {
    if (other is! GenreGroup || other.names.length != names.length) {
      return false;
    }
    for (var i = 0; i < names.length; i++) {
      if (other.names[i] != names[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(names);

  @override
  String toString() => 'GenreGroup($names)';
}
