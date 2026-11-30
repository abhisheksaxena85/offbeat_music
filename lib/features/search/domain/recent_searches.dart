import '../../library/domain/recent_search.dart';
import '../../library/domain/recent_search_repository.dart';
import 'search_text.dart';

/// "Recent searches" on the Search screen (S-11; WI-023, AC4).
///
/// - Newest first; searching again moves a query to the top.
/// - One entry per query: queries that differ only in case, accents,
///   punctuation or spacing ("Low Tide", "low  tide!") are the same search,
///   and the latest spelling is kept.
/// - At most [limit] entries: recording an eleventh removes the oldest.
/// - Text without words is not recorded.
class RecentSearches {
  RecentSearches(this._repository);

  /// How many searches are kept.
  static const int limit = 10;

  final RecentSearchRepository _repository;

  /// The recent searches, newest first; emits at once and on every change.
  Stream<List<RecentSearch>> watch() =>
      _repository.watchAll().map((all) => all.take(limit).toList());

  /// Records a search for [text] made at [at] (now, when the person runs
  /// it).
  Future<void> record(String text, {required DateTime at}) async {
    final query = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final key = _keyOf(query);
    if (key.isEmpty) return;

    // [at] is the newest, so the new search is first and keeps limit - 1
    // others. Concurrent records may briefly store one or two more; [watch]
    // still shows [limit], and the next record trims the rest.
    final removing = <String>[];
    var kept = 1;
    for (final stored in await _repository.all()) {
      if (stored.query == query) continue; // replaced by the save
      if (_keyOf(stored.query) == key || kept >= limit) {
        removing.add(stored.query);
      } else {
        kept++;
      }
    }
    await _repository.replace(
      RecentSearch(query: query, searchedAt: at),
      removing: removing,
    );
  }

  /// Removes one search (its × button). Returns false when it was not
  /// there.
  Future<bool> remove(String query) => _repository.delete(query);

  /// Removes every recent search ("Clear").
  Future<void> clear() => _repository.deleteAll();

  static String _keyOf(String query) => SearchQuery(query).keys.join(' ');
}
