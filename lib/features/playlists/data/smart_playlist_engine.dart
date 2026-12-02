import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../../library/data/library_query_support.dart';
import '../../library/domain/library_sort.dart';
import '../../library/domain/track.dart';
import '../domain/smart_playlist_rule.dart';

// The smart playlist rules engine (S-52; WI-047): a rule's conditions as
// one SQL `WHERE` over the library, then its sort and limit in Dart (text
// order as every Library list: `TextOrder`).
//
// The conditions read what the rest of the app shows: the year with its
// tag edit applied (`tag_overrides.year`, WI-046; genres have no tag edit),
// the plays recorded in the history (`play_events`, WI-025 / WI-055, so
// "Clear history" (WI-045) resets them), the date the song entered the
// library and whether it is liked. The stream re-runs whenever tracks, tag
// edits, plays or likes change ("Updates as you listen").

/// What a smart playlist's rules give: [tracks] in the rule's sort, cut to
/// its limit, and [matched], how many songs match before the limit.
final class SmartPlaylistResult {
  const SmartPlaylistResult({required this.tracks, required this.matched});

  static const SmartPlaylistResult empty = SmartPlaylistResult(
    tracks: [],
    matched: 0,
  );

  final List<Track> tracks;
  final int matched;

  @override
  bool operator ==(Object other) =>
      other is SmartPlaylistResult &&
      other.matched == matched &&
      _sameTracks(other.tracks, tracks);

  @override
  int get hashCode => Object.hash(matched, Object.hashAll(tracks));

  static bool _sameTracks(List<Track> a, List<Track> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// A `WHERE` clause (empty, or starting with `WHERE`) and its variables.
typedef SmartWhere = ({String sql, List<Variable<Object>> variables});

/// [conditions] combined by [match] as SQL over `tracks t LEFT JOIN
/// tag_overrides o` ([trackSelectSql]); no conditions: every song.
/// "Added within" counts back from [now].
SmartWhere smartWhereSql(
  SmartMatch match,
  List<SmartCondition> conditions,
  DateTime now,
) {
  if (conditions.isEmpty) return (sql: '', variables: const []);
  final variables = <Variable<Object>>[];
  final parts = [
    for (final condition in conditions)
      _conditionSql(condition, now, variables),
  ];
  final joiner = switch (match) {
    SmartMatch.all => ' AND ',
    SmartMatch.any => ' OR ',
  };
  return (sql: 'WHERE ${parts.join(joiner)}', variables: variables);
}

String _conditionSql(
  SmartCondition condition,
  DateTime now,
  List<Variable<Object>> variables,
) {
  switch (condition) {
    case GenreCondition(:final genre, :final exclude):
      variables.add(Variable<String>(genre));
      // A song with no genre is "not" every genre.
      return exclude ? '(t.genre IS NULL OR t.genre <> ?)' : '(t.genre = ?)';
    case YearCondition(:final from, :final to):
      variables
        ..add(Variable<int>(from))
        ..add(Variable<int>(to));
      // A song with no year matches no range.
      return '(COALESCE(o.year, t.year) BETWEEN ? AND ?)';
    case PlayCountCondition(:final comparison, :final count):
      variables.add(Variable<int>(count));
      final op = switch (comparison) {
        CountComparison.fewerThan => '<',
        CountComparison.moreThan => '>',
      };
      return '((SELECT COUNT(*) FROM play_events pe '
          'WHERE pe.track_id = t.id) $op ?)';
    case AddedWithinCondition(:final amount, :final unit):
      variables.add(Variable<DateTime>(addedSince(now, amount, unit)));
      return '(t.date_added >= ?)';
    case LikedCondition(:final liked):
      return liked
          ? '(EXISTS (SELECT 1 FROM likes lk WHERE lk.track_id = t.id))'
          : '(NOT EXISTS (SELECT 1 FROM likes lk WHERE lk.track_id = t.id))';
  }
}

/// The earliest date "Added within [amount] [unit]" keeps, counted back
/// from [now] in UTC: days and weeks as 24-hour days, months as calendar
/// months (the day clamped to the month's last: 31 March less one month
/// is 28 or 29 February).
DateTime addedSince(DateTime now, int amount, PeriodUnit unit) {
  final utc = storedDateTime(now);
  switch (unit) {
    case PeriodUnit.days:
      return utc.subtract(Duration(days: amount));
    case PeriodUnit.weeks:
      return utc.subtract(Duration(days: 7 * amount));
    case PeriodUnit.months:
      final monthIndex = utc.year * 12 + (utc.month - 1) - amount;
      final year = monthIndex ~/ 12;
      final month = monthIndex % 12 + 1;
      final lastDay = DateTime.utc(year, month + 1, 0).day;
      return DateTime.utc(
        year,
        month,
        utc.day > lastDay ? lastDay : utc.day,
        utc.hour,
        utc.minute,
        utc.second,
        utc.millisecond,
      );
  }
}

/// [tracks] in [sort], cut to [limit]. Ties fall back to title, then id,
/// so the order never depends on how SQLite returned the rows. [seed]
/// fixes [SmartSort.random]: the same songs come back in the same order
/// (the playlist's id), so the list does not reshuffle at every play.
List<Track> sortSmartTracks(
  List<ListedTrack> tracks,
  SmartSort sort, {
  int? limit,
  int seed = 0,
}) {
  final text = TextOrder();
  int byTitle(ListedTrack a, ListedTrack b) => thenBy([
    () => text(a.track.title, b.track.title),
    () => a.track.id.value.compareTo(b.track.id.value),
  ]);
  final int Function(ListedTrack, ListedTrack) compare = switch (sort) {
    SmartSort.newestFirst => (a, b) => thenBy([
      () => b.track.dateAdded.compareTo(a.track.dateAdded),
      () => byTitle(a, b),
    ]),
    SmartSort.oldestFirst => (a, b) => thenBy([
      () => a.track.dateAdded.compareTo(b.track.dateAdded),
      () => byTitle(a, b),
    ]),
    SmartSort.title => byTitle,
    SmartSort.artist => artistOrder(text),
    SmartSort.mostPlayed => (a, b) => popularOrder(a, b, text),
    SmartSort.leastPlayed => (a, b) => thenBy([
      () => a.plays.compareTo(b.plays),
      () => byTitle(a, b),
    ]),
    SmartSort.random => (a, b) => thenBy([
      () => _shuffleKey(a.track, seed).compareTo(_shuffleKey(b.track, seed)),
      () => a.track.id.value.compareTo(b.track.id.value),
    ]),
  };
  return sortedTracks(tracks, compare, limit: limit);
}

/// A stable pseudo-random number for [track] under [seed] (FNV-1a over the
/// id, mixed with the seed): the same on every run and every device.
int _shuffleKey(Track track, int seed) {
  var hash = 0x811c9dc5 ^ (seed & 0xffffffff);
  for (final unit in track.id.value.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  // A final mix so ids that differ in the last letter spread out.
  hash ^= hash >> 16;
  hash = (hash * 0x45d9f3b) & 0xffffffff;
  hash ^= hash >> 16;
  return hash;
}

/// The songs [rule] gives, kept current: re-runs whenever tracks, tag
/// edits, plays or likes change. [clock] gives "now" for "Added within",
/// read once when the stream starts (a screen opened again counts from
/// then). [seed] fixes the random sort (the playlist's id).
Stream<SmartPlaylistResult> watchSmartPlaylist(
  AppDatabase db, {
  required SmartMatch match,
  required List<SmartCondition> conditions,
  required SmartSort sort,
  int? limit,
  int seed = 0,
  DateTime Function() clock = DateTime.now,
}) {
  final where = smartWhereSql(match, conditions, clock());
  return db
      .customSelect(
        '$trackSelectSql ${where.sql}',
        variables: where.variables,
        readsFrom: {db.tracks, db.tagOverrides, db.playEvents, db.likes},
      )
      .watch()
      .map((rows) {
        final listed = [for (final row in rows) readListedTrack(db, row)];
        return SmartPlaylistResult(
          tracks: sortSmartTracks(listed, sort, limit: limit, seed: seed),
          matched: listed.length,
        );
      });
}

/// [watchSmartPlaylist] for a stored [rule] (seeded with its playlist id).
Stream<SmartPlaylistResult> watchSmartPlaylistRule(
  AppDatabase db,
  SmartPlaylistRule rule, {
  DateTime Function() clock = DateTime.now,
}) => watchSmartPlaylist(
  db,
  match: rule.match,
  conditions: rule.conditions,
  sort: rule.sort,
  limit: rule.limit,
  seed: rule.playlistId,
  clock: clock,
);
