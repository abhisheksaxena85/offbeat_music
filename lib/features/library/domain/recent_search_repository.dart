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

  /// Every recent search, newest first; emits at once and on every change.
  Stream<List<RecentSearch>> watchAll();

  /// In one transaction: removes the searches for [removing], then saves
  /// [search] as [save] does (WI-023: dedupe and cap without a moment where
  /// the list is half-changed).
  Future<void> replace(
    RecentSearch search, {
    Iterable<String> removing = const [],
  });

  /// Removes every recent search ("Clear").
  Future<void> deleteAll();
}
