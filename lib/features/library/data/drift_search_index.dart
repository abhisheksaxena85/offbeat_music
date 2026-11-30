import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/album.dart';
import '../domain/artist.dart';
import '../domain/media_id.dart';
import '../domain/playlist_summary.dart';
import '../domain/search_index.dart';
import '../domain/track.dart';
import 'drift_album_repository.dart';
import 'drift_artist_repository.dart';
import 'drift_library_listings.dart';
import 'library_query_support.dart';

/// [SearchIndex] on the FTS5 table `track_search`
/// (`lib/core/database/search.drift`) and the library tables.
///
/// Every word becomes a quoted FTS5 prefix (`"low"* "ti"*`), so FTS5 syntax
/// in a word is matched as text and never parsed. A FTS5 row is joined back
/// to its track by rowid and id, so a stale index row never surfaces.
class DriftSearchIndex implements SearchIndex {
  DriftSearchIndex(this._db);

  final AppDatabase _db;

  static const String _fields = '{title artist album}';

  @override
  Future<List<SongCandidate>> songsByTitle(List<String> words) async {
    final match = ftsPrefixQueryFor(words);
    if (match == null) return const [];
    return _songs('track_search MATCH ?1', [
      Variable.withString('title : ($match)'),
    ]);
  }

  @override
  Future<List<SongCandidate>> songsByArtistOrAlbum(List<String> words) async {
    final match = ftsPrefixQueryFor(words);
    if (match == null) return const [];
    return _songs(
      'track_search MATCH ?1 AND s.rowid NOT IN '
      '(SELECT rowid FROM track_search WHERE track_search MATCH ?2)',
      [
        Variable.withString('$_fields : ($match)'),
        Variable.withString('title : ($match)'),
      ],
    );
  }

  Future<List<SongCandidate>> _songs(
    String where,
    List<Variable<Object>> variables,
  ) async {
    final rows = await _db.customSelect('''
SELECT t.id AS id, s.title AS title,
  (SELECT COUNT(*) FROM play_events e WHERE e.track_id = t.id) AS plays
FROM track_search s
  INNER JOIN tracks t ON t.rowid = s.rowid AND t.id = s.track_id
WHERE $where''', variables: variables).get();
    return [
      for (final row in rows)
        SongCandidate(
          id: MediaId.parse(row.read<String>('id')),
          title: row.read<String>('title'),
          plays: row.read<int>('plays'),
        ),
    ];
  }

  @override
  Future<List<LyricsCandidate>> lyrics(
    List<String> words, {
    required int limit,
  }) async {
    checkLimit(limit);
    final match = ftsPrefixQueryFor(words);
    if (match == null) return const [];
    final rows = await _db
        .customSelect(
          '''
SELECT t.id AS id, s.title AS title, s.lyrics AS lyrics,
  (SELECT COUNT(*) FROM play_events e WHERE e.track_id = t.id) AS plays
FROM track_search s
  INNER JOIN tracks t ON t.rowid = s.rowid AND t.id = s.track_id
WHERE track_search MATCH ?1
  AND s.rowid NOT IN
    (SELECT rowid FROM track_search WHERE track_search MATCH ?2)
ORDER BY bm25(track_search)
LIMIT ?3''',
          variables: [
            Variable.withString('lyrics : ($match)'),
            Variable.withString('$_fields : ($match)'),
            Variable.withInt(limit),
          ],
        )
        .get();
    return [
      for (final row in rows)
        LyricsCandidate(
          id: MediaId.parse(row.read<String>('id')),
          title: row.read<String>('title'),
          lyrics: row.read<String>('lyrics'),
          plays: row.read<int>('plays'),
        ),
    ];
  }

  @override
  Future<List<Track>> tracks(List<MediaId> ids) async {
    if (ids.isEmpty) return const [];
    final values = [for (final id in ids) id.value];
    final rows = await _db
        .customSelect(
          '$trackSelectSql WHERE t.id IN '
          '(${List.filled(values.length, '?').join(', ')})',
          variables: [for (final v in values) Variable.withString(v)],
        )
        .get();
    final byId = {
      for (final row in rows)
        row.read<String>('id'): readListedTrack(_db, row).track,
    };
    return [for (final v in values) ?byId[v]];
  }

  @override
  Future<List<Album>> albums() async => [
    for (final row in await _db.select(_db.albums).get()) albumFromRow(row),
  ];

  @override
  Future<List<Artist>> artists() async => [
    for (final row in await _db.select(_db.artists).get()) artistFromRow(row),
  ];

  @override
  Future<List<PlaylistSummary>> playlists() async {
    final rows = await _db
        .customSelect(
          'SELECT p.*, (SELECT COUNT(*) FROM playlist_entries e '
          'WHERE e.playlist_id = p.id) AS entry_count FROM playlists p',
        )
        .get();
    return [
      for (final row in rows)
        playlistSummaryFromRow(
          _db.playlists.map(row.data),
          row.read<int>('entry_count'),
        ),
    ];
  }
}

/// An FTS5 expression matching rows where every word in [words] starts a
/// word (`"low"* "ti"*`), or null when there are no non-empty words. Each
/// word is quoted (inner quotes doubled), so FTS5 syntax in it is text.
String? ftsPrefixQueryFor(List<String> words) {
  final kept = words.where((word) => word.isNotEmpty);
  if (kept.isEmpty) return null;
  return kept.map((word) => '"${word.replaceAll('"', '""')}"*').join(' ');
}
