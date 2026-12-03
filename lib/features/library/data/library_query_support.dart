import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/library_sort.dart';
import '../domain/track.dart';
import 'track_rows.dart';

// Shared pieces of the library queries (WI-023): reading a track with its
// tag override and play counts in one row, and comparators that order by
// the sort key (`sortKeyOf`) the way every Library list does.
//
// Text order is done in Dart, not with `COLLATE NOCASE`: SQLite folds ASCII
// only, so "Élan" would sort after "Zed".

// Effective album and artist (ADR-010, WI-046): where a song is grouped
// once its tag edits are applied. A song whose album (artist) is not edited
// stays in its file's album (artist). An edited song joins the album with
// that title and album artist (artist) with that name among the songs not
// edited that way, else every song edited to it forms one group `tag:<n>`,
// n the smallest MediaStore id among them. The `CASE` runs the lookups only
// for edited songs. [t] and [o] are the aliases of `tracks` and its
// `tag_overrides` row in the query using the expression.

/// The album artist a song is grouped under: the album artist tag, else
/// the artist (edited or not).
String _albumArtistKeySql(String t, String o) =>
    "COALESCE(NULLIF($t.album_artist, ''), $o.artist, $t.artist)";

/// The number of a song's MediaStore id (`ms:42` → 42).
String _sourceNumberSql(String t) =>
    "CAST(substr($t.id, instr($t.id, ':') + 1) AS INTEGER)";

/// SQL for the effective album id of the song [t] with override [o].
String effectiveAlbumIdSql(String t, String o) =>
    '''
(CASE WHEN $o.album IS NULL THEN $t.album_id ELSE COALESCE(
  (SELECT MIN(xa.album_id) FROM tracks xa
     LEFT JOIN tag_overrides xao ON xao.track_id = xa.id
   WHERE xao.album IS NULL AND xa.album = $o.album
     AND ${_albumArtistKeySql('xa', 'xao')} = ${_albumArtistKeySql(t, o)}),
  (SELECT 'tag:' || MIN(${_sourceNumberSql('xb')}) FROM tracks xb
     INNER JOIN tag_overrides xbo ON xbo.track_id = xb.id
   WHERE xbo.album = $o.album
     AND ${_albumArtistKeySql('xb', 'xbo')} = ${_albumArtistKeySql(t, o)})
) END)''';

/// SQL for the effective artist id of the song [t] with override [o].
String effectiveArtistIdSql(String t, String o) =>
    '''
(CASE WHEN $o.artist IS NULL THEN $t.artist_id ELSE COALESCE(
  (SELECT MIN(xc.artist_id) FROM tracks xc
     LEFT JOIN tag_overrides xco ON xco.track_id = xc.id
   WHERE xco.artist IS NULL AND xc.artist = $o.artist),
  (SELECT 'tag:' || MIN(${_sourceNumberSql('xd')}) FROM tracks xd
     INNER JOIN tag_overrides xdo ON xdo.track_id = xd.id
   WHERE xdo.artist = $o.artist)
) END)''';

/// SQL true when the song [t] (override [o]) is in the album whose id is
/// the SQL value [id]; uses the `album_id` index for songs not edited.
String inAlbumSql(String t, String o, String id) =>
    '(($o.album IS NULL AND $t.album_id = $id) OR '
    '($o.album IS NOT NULL AND ${effectiveAlbumIdSql(t, o)} = $id))';

/// SQL listing one row per effective album (`group_id`) with [aggregate]
/// over its songs (`value`), e.g. `MAX(t.date_added)`; with [plays], over
/// its plays (`e`, joined to their songs). Meant to be `LEFT JOIN`ed on the
/// album's id: one pass over the songs instead of one per album (WI-052:
/// the correlated `inAlbumSql` sub-query cannot use the `album_id` index,
/// so it read every song once per album).
String perAlbumSql(String aggregate, {bool plays = false}) =>
    _perGroupSql(effectiveAlbumIdSql, aggregate, plays: plays);

/// [perAlbumSql] for effective artists.
String perArtistSql(String aggregate, {bool plays = false}) =>
    _perGroupSql(effectiveArtistIdSql, aggregate, plays: plays);

String _perGroupSql(
  String Function(String t, String o) effectiveId,
  String aggregate, {
  required bool plays,
}) =>
    '''
SELECT ${effectiveId('t', 'o')} AS group_id, $aggregate AS value
FROM ${plays ? 'play_events e INNER JOIN tracks t ON t.id = e.track_id' : 'tracks t'}
  LEFT JOIN tag_overrides o ON o.track_id = t.id
GROUP BY group_id''';

/// SQL true when the song [t] (override [o]) is by the artist whose id is
/// the SQL value [id]; uses the `artist_id` index for songs not edited.
String byArtistSql(String t, String o, String id) =>
    '(($o.artist IS NULL AND $t.artist_id = $id) OR '
    '($o.artist IS NOT NULL AND ${effectiveArtistIdSql(t, o)} = $id))';

/// The columns of a track (`t.*`), its override (prefixed `o.`, read with
/// `tablePrefix: 'o'`) and its effective album and artist ids
/// (`eff_album_id`, `eff_artist_id`), for `tracks t LEFT JOIN
/// tag_overrides o`.
final String trackColumnsSql =
    '''
t.*,
  o.track_id AS "o.track_id", o.title AS "o.title", o.artist AS "o.artist",
  o.album AS "o.album", o.year AS "o.year",
  o.track_number AS "o.track_number", o.artwork_path AS "o.artwork_path",
  o.updated_at AS "o.updated_at",
  ${effectiveAlbumIdSql('t', 'o')} AS eff_album_id,
  ${effectiveArtistIdSql('t', 'o')} AS eff_artist_id''';

/// `SELECT` of a track with its override (see [trackColumnsSql]). Add the
/// `WHERE` clause after it.
final String trackOnlySelectSql =
    '''
SELECT $trackColumnsSql
FROM tracks t
  LEFT JOIN tag_overrides o ON o.track_id = t.id''';

/// `SELECT` of a track (see [trackColumnsSql]), its counted plays and its
/// last play. Add the `WHERE` clause after it.
final String trackSelectSql =
    '''
SELECT $trackColumnsSql,
  (SELECT COUNT(*) FROM play_events e WHERE e.track_id = t.id) AS plays,
  (SELECT MAX(e.played_at) FROM play_events e WHERE e.track_id = t.id)
    AS last_played
FROM tracks t
  LEFT JOIN tag_overrides o ON o.track_id = t.id''';

/// A track with the play counts the "recent" and "popular" orders need.
final class ListedTrack {
  const ListedTrack(this.track, this.plays, this.lastPlayed);

  final Track track;
  final int plays;
  final DateTime? lastPlayed;
}

/// Runs [trackSelectSql] + [where] as a stream of [ListedTrack]s that
/// re-runs whenever tracks, overrides or plays change.
Stream<List<ListedTrack>> watchListedTracks(
  AppDatabase db, {
  String where = '',
  List<Variable<Object>> variables = const [],
}) => db
    .customSelect(
      '$trackSelectSql $where',
      variables: variables,
      readsFrom: {db.tracks, db.tagOverrides, db.playEvents},
    )
    .watch()
    .map((rows) => [for (final row in rows) readListedTrack(db, row)]);

/// One row of [trackSelectSql].
ListedTrack readListedTrack(AppDatabase db, QueryRow row) => ListedTrack(
  readSelectedTrack(db, row),
  row.read<int>('plays'),
  row.readNullable<DateTime>('last_played'),
);

/// The track of a row with [trackColumnsSql]: override applied, grouped in
/// its effective album and artist.
Track readSelectedTrack(AppDatabase db, QueryRow row) {
  final data = row.data;
  final override = data['o.track_id'] == null
      ? null
      : db.tagOverrides.map(data, tablePrefix: 'o');
  return readTrack(
    db.tracks.map(data),
    override,
    albumId: row.read<String>('eff_album_id'),
    artistId: row.read<String>('eff_artist_id'),
  );
}

/// Newest first; null (never) last.
int newestFirst(DateTime? a, DateTime? b) {
  if (a == null || b == null) {
    return a == null ? (b == null ? 0 : 1) : -1;
  }
  return b.compareTo(a);
}

/// Smallest first; null (unknown) last.
int smallestFirst(int? a, int? b) {
  if (a == null || b == null) {
    return a == null ? (b == null ? 0 : 1) : -1;
  }
  return a.compareTo(b);
}

/// Largest first; null (unknown) last.
int largestFirst(int? a, int? b) {
  if (a == null || b == null) {
    return a == null ? (b == null ? 0 : 1) : -1;
  }
  return b.compareTo(a);
}

/// The first non-zero comparison, or 0.
int thenBy(Iterable<int Function()> comparisons) {
  for (final compare in comparisons) {
    final result = compare();
    if (result != 0) return result;
  }
  return 0;
}

/// Album order: disc, track number (unnumbered last), title, id.
int Function(ListedTrack, ListedTrack) albumOrder(TextOrder text) =>
    (a, b) => thenBy([
      () => smallestFirst(a.track.discNumber, b.track.discNumber),
      () => smallestFirst(a.track.trackNumber, b.track.trackNumber),
      () => text(a.track.title, b.track.title),
      () => a.track.id.value.compareTo(b.track.id.value),
    ]);

/// [LibrarySort.artist] for tracks: artist, album, then [albumOrder].
int Function(ListedTrack, ListedTrack) artistOrder(TextOrder text) {
  final inAlbum = albumOrder(text);
  return (a, b) => thenBy([
    () => text(a.track.artist, b.track.artist),
    () => text(a.track.album, b.track.album),
    () => inAlbum(a, b),
  ]);
}

/// "Popular": most plays, then most recently played, then title, id.
int popularOrder(ListedTrack a, ListedTrack b, TextOrder text) => thenBy([
  () => b.plays.compareTo(a.plays),
  () => newestFirst(a.lastPlayed, b.lastPlayed),
  () => text(a.track.title, b.track.title),
  () => a.track.id.value.compareTo(b.track.id.value),
]);

/// [tracks] sorted by [compare], as plain tracks.
List<Track> sortedTracks(
  List<ListedTrack> tracks,
  int Function(ListedTrack, ListedTrack) compare, {
  int? limit,
}) {
  final sorted = [...tracks]..sort(compare);
  final kept = limit == null ? sorted : sorted.take(limit);
  return [for (final listed in kept) listed.track];
}

/// Throws [ArgumentError] unless [limit] is positive.
void checkLimit(int limit) {
  if (limit < 1) {
    throw ArgumentError.value(limit, 'limit', 'Must be at least 1');
  }
}
