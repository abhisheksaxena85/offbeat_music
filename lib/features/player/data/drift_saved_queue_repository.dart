import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../../library/domain/media_id.dart';
import '../domain/saved_queue.dart';

/// [SavedQueueRepository] on `saved_queues` and `saved_queue_entries`
/// (entries are deleted with their queue, `ON DELETE CASCADE`).
class DriftSavedQueueRepository implements SavedQueueRepository {
  /// [clock] gives the time for `createdAt`.
  DriftSavedQueueRepository(this._db, {this._clock = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Stream<List<SavedQueue>> watchAll() {
    final count = _db.savedQueueEntries.position.count();
    final query =
        _db.select(_db.savedQueues).join([
            leftOuterJoin(
              _db.savedQueueEntries,
              _db.savedQueueEntries.queueId.equalsExp(_db.savedQueues.id),
              useColumns: false,
            ),
          ])
          ..addColumns([count])
          ..groupBy([_db.savedQueues.id])
          ..orderBy([
            OrderingTerm.desc(_db.savedQueues.createdAt),
            OrderingTerm.desc(_db.savedQueues.id),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          _queueOf(row.readTable(_db.savedQueues), row.read(count) ?? 0),
      ],
    );
  }

  @override
  Future<List<MediaId>> trackIds(int id) async {
    final rows =
        await (_db.select(_db.savedQueueEntries)
              ..where((e) => e.queueId.equals(id))
              ..orderBy([(e) => OrderingTerm.asc(e.position)]))
            .get();
    return [for (final row in rows) MediaId.parse(row.trackId)];
  }

  @override
  Future<SavedQueue> save(String name, List<MediaId> trackIds) async {
    final trimmed = _checkName(name);
    if (trackIds.isEmpty) {
      throw ArgumentError.value(trackIds, 'trackIds', 'must not be empty');
    }
    final createdAt = storedDateTime(_clock());
    return _db.transaction(() async {
      final id = await _db
          .into(_db.savedQueues)
          .insert(
            SavedQueuesCompanion.insert(name: trimmed, createdAt: createdAt),
          );
      await _db.batch((batch) {
        batch.insertAll(_db.savedQueueEntries, [
          for (var i = 0; i < trackIds.length; i++)
            SavedQueueEntriesCompanion.insert(
              queueId: id,
              position: i,
              trackId: trackIds[i].value,
            ),
        ]);
      });
      return SavedQueue(
        id: id,
        name: trimmed,
        trackCount: trackIds.length,
        createdAt: createdAt,
      );
    });
  }

  @override
  Future<void> rename(int id, String name) async {
    final trimmed = _checkName(name);
    final changed =
        await (_db.update(_db.savedQueues)..where((q) => q.id.equals(id)))
            .write(SavedQueuesCompanion(name: Value(trimmed)));
    if (changed == 0) {
      throw ArgumentError.value(id, 'id', 'no saved queue with this id');
    }
  }

  @override
  Future<bool> delete(int id) async {
    final deleted = await (_db.delete(
      _db.savedQueues,
    )..where((q) => q.id.equals(id))).go();
    return deleted > 0;
  }

  static String _checkName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be blank');
    }
    return trimmed;
  }

  static SavedQueue _queueOf(SavedQueueRow row, int count) => SavedQueue(
    id: row.id,
    name: row.name,
    trackCount: count,
    createdAt: row.createdAt,
  );
}
