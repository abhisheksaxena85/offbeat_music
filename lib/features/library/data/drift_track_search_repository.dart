import '../../../core/database/app_database.dart';
import '../domain/media_id.dart';
import '../domain/track_search_repository.dart';

/// [TrackSearchRepository] on the FTS5 table `track_search`
/// (`lib/core/database/search.drift`).
class DriftTrackSearchRepository implements TrackSearchRepository {
  DriftTrackSearchRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<MediaId>> search(String text) async {
    final query = ftsQueryFor(text);
    if (query == null) return const [];
    final ids = await _db.searchTracks(query).get();
    return [for (final id in ids) MediaId.parse(id)];
  }

  @override
  Future<void> rebuild() => _db.transaction(() async {
    await _db.clearTrackSearch();
    await _db.fillTrackSearch();
  });
}

/// An FTS5 query that matches rows containing every word of [text], or null
/// when [text] has no words.
///
/// Each whitespace-separated word becomes a quoted string (inner quotes
/// doubled), so FTS5 syntax in [text] (`AND`, `NEAR`, `*`, `:`, `-`,
/// parentheses, quotes) is matched as text and never parsed. A word that the
/// tokenizer splits (`rock'n'roll`) matches as a phrase.
String? ftsQueryFor(String text) {
  final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  if (words.isEmpty) return null;
  return words.map((word) => '"${word.replaceAll('"', '""')}"').join(' ');
}
