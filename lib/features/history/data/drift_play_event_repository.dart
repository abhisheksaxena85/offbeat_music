import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../../library/domain/media_id.dart';
import '../domain/play_event.dart';
import '../domain/play_event_repository.dart';
import '../domain/play_source.dart';

/// [PlayEventRepository] on the `play_events` table.
class DriftPlayEventRepository implements PlayEventRepository {
  DriftPlayEventRepository(this._db);

  final AppDatabase _db;

  @override
  Future<PlayEvent> record({
    required MediaId trackId,
    required DateTime playedAt,
    required Duration listened,
    PlaySource source = PlaySource.other,
  }) async {
    final stored = storedDateTime(playedAt);
    final listenedMs = listened.inMilliseconds;
    final id = await _db
        .into(_db.playEvents)
        .insert(
          PlayEventsCompanion.insert(
            trackId: trackId.value,
            playedAt: stored,
            listenedMs: listenedMs,
            sourceKind: Value(source.storedKind),
            sourceId: Value(source.storedId),
          ),
        );
    return PlayEvent(
      id: id,
      trackId: trackId,
      playedAt: stored,
      listened: Duration(milliseconds: listenedMs),
      source: source,
    );
  }

  @override
  Future<PlayEvent?> byId(int id) async {
    final row = await (_db.select(
      _db.playEvents,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<List<PlayEvent>> all() async {
    final rows =
        await (_db.select(_db.playEvents)..orderBy([
              (e) => OrderingTerm.desc(e.playedAt),
              (e) => OrderingTerm.desc(e.id),
            ]))
            .get();
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Stream<int> watchPlayCount(MediaId trackId) {
    final count = _db.playEvents.id.count();
    final query = _db.selectOnly(_db.playEvents)
      ..addColumns([count])
      ..where(_db.playEvents.trackId.equals(trackId.value));
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  @override
  Stream<DateTime?> watchLastPlayed(MediaId trackId) {
    // The newest row rather than `max(played_at)`: drift's aggregate on a
    // date stored as text drops the milliseconds.
    final query = _db.select(_db.playEvents)
      ..where((e) => e.trackId.equals(trackId.value))
      ..orderBy([
        (e) => OrderingTerm.desc(e.playedAt),
        (e) => OrderingTerm.desc(e.id),
      ])
      ..limit(1);
    return query.watchSingleOrNull().map((row) => row?.playedAt);
  }

  @override
  Future<bool> update(PlayEvent event) async {
    final changed =
        await (_db.update(
          _db.playEvents,
        )..where((e) => e.id.equals(event.id))).write(
          PlayEventsCompanion(
            trackId: Value(event.trackId.value),
            playedAt: Value(storedDateTime(event.playedAt)),
            listenedMs: Value(event.listened.inMilliseconds),
            sourceKind: Value(event.source.storedKind),
            sourceId: Value(event.source.storedId),
          ),
        );
    return changed > 0;
  }

  @override
  Future<bool> delete(int id) async {
    final removed = await (_db.delete(
      _db.playEvents,
    )..where((e) => e.id.equals(id))).go();
    return removed > 0;
  }

  @override
  Future<int> clear() => _db.delete(_db.playEvents).go();
}

PlayEvent _fromRow(PlayEventRow row) => PlayEvent(
  id: row.id,
  trackId: MediaId.parse(row.trackId),
  playedAt: row.playedAt,
  listened: Duration(milliseconds: row.listenedMs),
  source: PlaySource.fromStored(row.sourceKind, row.sourceId),
);
