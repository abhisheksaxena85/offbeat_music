import 'recent_search.dart';

/// Stores "Recent searches" (S-11; ADR-004), one per query text.
///
/// Timestamps come back in UTC with whole milliseconds.
abstract interface class RecentSearchRepository {
  /// Adds [search], or moves the stored search with the same query to
  /// [RecentSearch.searchedAt].
  Future<void> save(RecentSearch search);

  /// Every recent search, newest first.
  Future<List<RecentSearch>> all();

  /// Removes the search for [query]. Returns false when there was none.
  Future<bool> delete(String query);
}
