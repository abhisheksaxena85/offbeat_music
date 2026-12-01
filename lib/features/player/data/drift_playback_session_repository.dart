import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../../history/domain/play_source.dart';
import '../../library/domain/media_id.dart';
import '../domain/playback_session.dart';
import '../domain/repeat_mode.dart';

/// [PlaybackSessionRepository] on the one-row `playback_sessions` table.
///
/// Track ids and the play order are JSON arrays, so a queue of any length
/// is one row; moving on while playing ([savePlace]) writes two numbers.
class DriftPlaybackSessionRepository implements PlaybackSessionRepository {
  DriftPlaybackSessionRepository(this._db);

  final AppDatabase _db;

  static const int _rowId = 0;

  @override
  Future<PlaybackSession?> load() async {
    final row = await (_db.select(
      _db.playbackSessions,
    )..where((s) => s.id.equals(_rowId))).getSingleOrNull();
    if (row == null) return null;
    try {
      final ids = [
        for (final value in jsonDecode(row.trackIdsJson) as List)
          MediaId.parse(value as String),
      ];
      final order = row.playOrderJson == null
          ? null
          : [for (final i in jsonDecode(row.playOrderJson!) as List) i as int];
      return PlaybackSession(
        trackIds: ids,
        playOrder: order,
        currentIndex: row.currentIndex,
        position: Duration(milliseconds: row.positionMs),
        shuffle: row.shuffle,
        repeat: RepeatMode.values.byName(row.repeat),
        source: PlaySource.fromStored(row.sourceKind, row.sourceId),
        savedAt: row.savedAt,
      );
    } on Object {
      // A row this version cannot read (e.g. written by a newer one): no
      // session rather than a failed start.
      return null;
    }
  }

  @override
  Future<void> save(PlaybackSession session) async {
    await _db
        .into(_db.playbackSessions)
        .insertOnConflictUpdate(
          PlaybackSessionsCompanion.insert(
            id: const Value(_rowId),
            trackIdsJson: jsonEncode([
              for (final id in session.trackIds) id.value,
            ]),
            playOrderJson: Value(
              session.playOrder == null ? null : jsonEncode(session.playOrder),
            ),
            currentIndex: Value(session.currentIndex),
            positionMs: session.position.inMilliseconds,
            shuffle: session.shuffle,
            repeat: session.repeat.name,
            savedAt: storedDateTime(session.savedAt),
            sourceKind: Value(session.source.storedKind),
            sourceId: Value(session.source.storedId),
          ),
        );
  }

  @override
  Future<void> savePlace({
    required int? currentIndex,
    required Duration position,
    required DateTime savedAt,
  }) async {
    await (_db.update(
      _db.playbackSessions,
    )..where((s) => s.id.equals(_rowId))).write(
      PlaybackSessionsCompanion(
        currentIndex: Value(currentIndex),
        positionMs: Value(position.inMilliseconds),
        savedAt: Value(storedDateTime(savedAt)),
      ),
    );
  }

  @override
  Future<void> clear() async {
    await (_db.delete(
      _db.playbackSessions,
    )..where((s) => s.id.equals(_rowId))).go();
  }
}
