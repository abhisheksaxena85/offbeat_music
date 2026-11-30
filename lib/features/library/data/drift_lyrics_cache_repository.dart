import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../domain/lyrics_cache_entry.dart';
import '../domain/lyrics_cache_repository.dart';
import '../domain/media_id.dart';

/// [LyricsCacheRepository] on the `lyrics_cache` table. Saving or deleting
/// an entry also updates the search index (`search.drift` triggers).
class DriftLyricsCacheRepository implements LyricsCacheRepository {
  DriftLyricsCacheRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(LyricsCacheEntry entry) => _db
      .into(_db.lyricsCache)
      .insertOnConflictUpdate(
        LyricsCacheCompanion.insert(
          trackId: entry.trackId.value,
          kind: entry.kind.name,
          lyricsText: entry.text,
          trackModifiedAt: storedDateTime(entry.trackModifiedAt),
          cachedAt: storedDateTime(entry.cachedAt),
        ),
      );

  @override
  Future<LyricsCacheEntry?> forTrack(MediaId trackId) async {
    final row = await (_db.select(
      _db.lyricsCache,
    )..where((l) => l.trackId.equals(trackId.value))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<bool> delete(MediaId trackId) async {
    final removed = await (_db.delete(
      _db.lyricsCache,
    )..where((l) => l.trackId.equals(trackId.value))).go();
    return removed > 0;
  }
}

LyricsCacheEntry _fromRow(LyricsCacheRow row) => LyricsCacheEntry(
  trackId: MediaId.parse(row.trackId),
  kind: LyricsKind.values.byName(row.kind),
  text: row.lyricsText,
  trackModifiedAt: row.trackModifiedAt,
  cachedAt: row.cachedAt,
);
