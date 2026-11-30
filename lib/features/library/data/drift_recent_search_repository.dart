import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../domain/recent_search.dart';
import '../domain/recent_search_repository.dart';

/// [RecentSearchRepository] on the `recent_searches` table.
class DriftRecentSearchRepository implements RecentSearchRepository {
  DriftRecentSearchRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(RecentSearch search) => _db
      .into(_db.recentSearches)
      .insertOnConflictUpdate(
        RecentSearchesCompanion.insert(
          query: search.query,
          searchedAt: storedDateTime(search.searchedAt),
        ),
      );

  @override
  Future<List<RecentSearch>> all() async {
    final rows =
        await (_db.select(_db.recentSearches)..orderBy([
              (s) => OrderingTerm.desc(s.searchedAt),
              (s) => OrderingTerm.asc(s.query),
            ]))
            .get();
    return [
      for (final row in rows)
        RecentSearch(query: row.query, searchedAt: row.searchedAt),
    ];
  }

  @override
  Future<bool> delete(String query) async {
    final removed = await (_db.delete(
      _db.recentSearches,
    )..where((s) => s.query.equals(query))).go();
    return removed > 0;
  }
}
