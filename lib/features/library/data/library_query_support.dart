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

/// `SELECT` of a track (`t.*`), its override (columns prefixed `o.`, read
/// with `tablePrefix: 'o'`), its counted plays and its last play. Add the
/// `WHERE` clause after it.
const String trackSelectSql = '''
SELECT t.*,
  o.track_id AS "o.track_id", o.title AS "o.title", o.artist AS "o.artist",
  o.album AS "o.album", o.year AS "o.year",
  o.track_number AS "o.track_number", o.artwork_path AS "o.artwork_path",
  o.updated_at AS "o.updated_at",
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
ListedTrack readListedTrack(AppDatabase db, QueryRow row) {
  final data = row.data;
  final override = data['o.track_id'] == null
      ? null
      : db.tagOverrides.map(data, tablePrefix: 'o');
  return ListedTrack(
    readTrack(db.tracks.map(data), override),
    row.read<int>('plays'),
    row.readNullable<DateTime>('last_played'),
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
