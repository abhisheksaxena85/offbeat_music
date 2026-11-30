import '../../../core/database/app_database.dart';
import '../domain/folder.dart';
import '../domain/folder_repository.dart';

/// [FolderRepository] on the `folders` table.
class DriftFolderRepository implements FolderRepository {
  DriftFolderRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(Folder folder) => _db
      .into(_db.folders)
      .insertOnConflictUpdate(
        FoldersCompanion.insert(
          path: folder.path,
          trackCount: folder.trackCount,
        ),
      );

  @override
  Future<Folder?> byPath(String path) async {
    final row = await (_db.select(
      _db.folders,
    )..where((f) => f.path.equals(path))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<List<Folder>> all() async {
    final rows = await _db.select(_db.folders).get();
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<bool> delete(String path) async {
    final removed = await (_db.delete(
      _db.folders,
    )..where((f) => f.path.equals(path))).go();
    return removed > 0;
  }
}

Folder _fromRow(FolderRow row) =>
    Folder(path: row.path, trackCount: row.trackCount);
