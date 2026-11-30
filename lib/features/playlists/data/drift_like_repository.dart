import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../../library/domain/media_id.dart';
import '../domain/like.dart';
import '../domain/like_repository.dart';

/// [LikeRepository] on the `likes` table.
class DriftLikeRepository implements LikeRepository {
  DriftLikeRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(Like like) => _db
      .into(_db.likes)
      .insertOnConflictUpdate(
        LikesCompanion.insert(
          trackId: like.trackId.value,
          likedAt: storedDateTime(like.likedAt),
        ),
      );

  @override
  Future<Like?> forTrack(MediaId trackId) async {
    final row = await (_db.select(
      _db.likes,
    )..where((l) => l.trackId.equals(trackId.value))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<List<Like>> all() async => [
    for (final row in await _newestFirst().get()) _fromRow(row),
  ];

  @override
  Stream<List<Like>> watchAll() => _newestFirst().watch().map(
    (rows) => [for (final row in rows) _fromRow(row)],
  );

  @override
  Stream<bool> watchIsLiked(MediaId trackId) =>
      (_db.select(_db.likes)..where((l) => l.trackId.equals(trackId.value)))
          .watchSingleOrNull()
          .map((row) => row != null);

  SimpleSelectStatement<$LikesTable, LikeRow> _newestFirst() =>
      _db.select(_db.likes)..orderBy([
        (l) => OrderingTerm.desc(l.likedAt),
        (l) => OrderingTerm.asc(l.trackId),
      ]);

  @override
  Future<bool> delete(MediaId trackId) async {
    final removed = await (_db.delete(
      _db.likes,
    )..where((l) => l.trackId.equals(trackId.value))).go();
    return removed > 0;
  }
}

Like _fromRow(LikeRow row) =>
    Like(trackId: MediaId.parse(row.trackId), likedAt: row.likedAt);
