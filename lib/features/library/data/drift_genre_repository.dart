import '../../../core/database/app_database.dart';
import '../domain/genre.dart';
import '../domain/genre_repository.dart';

/// [GenreRepository] on the `genres` table.
class DriftGenreRepository implements GenreRepository {
  DriftGenreRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(Genre genre) => _db
      .into(_db.genres)
      .insertOnConflictUpdate(
        GenresCompanion.insert(name: genre.name, trackCount: genre.trackCount),
      );

  @override
  Future<Genre?> byName(String name) async {
    final row = await (_db.select(
      _db.genres,
    )..where((g) => g.name.equals(name))).getSingleOrNull();
    return row == null ? null : genreFromRow(row);
  }

  @override
  Future<List<Genre>> all() async {
    final rows = await _db.select(_db.genres).get();
    return [for (final row in rows) genreFromRow(row)];
  }

  @override
  Future<bool> delete(String name) async {
    final removed = await (_db.delete(
      _db.genres,
    )..where((g) => g.name.equals(name))).go();
    return removed > 0;
  }
}

/// The genre in [row] (shared with the library queries).
Genre genreFromRow(GenreRow row) =>
    Genre(name: row.name, trackCount: row.trackCount);
