import 'genre.dart';

/// Stores the library's genres, keyed by name (ADR-004).
abstract interface class GenreRepository {
  /// Adds [genre], or replaces the stored genre with the same name.
  Future<void> save(Genre genre);

  /// The genre called [name] (exact match), or null when there is none.
  Future<Genre?> byName(String name);

  /// Every genre, in no particular order.
  Future<List<Genre>> all();

  /// Removes the genre called [name]. Returns false when there was none.
  Future<bool> delete(String name);
}
