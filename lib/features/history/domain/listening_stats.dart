import '../../library/domain/library_listings.dart';
import '../../library/domain/media_id.dart';
import '../../library/domain/track.dart';

// Listening stats (S-62, WI-048) and You's week (S-15): one aggregation of
// the counted plays (WI-025), so both screens give the same totals for the
// same week. Pure Dart.
//
// A play counts, whole, toward the local calendar day it started on (as
// History and You's bars count it, WI-040): its listened time, not the
// track's length. Days are calendar dates, so a day with a clock change
// still runs midnight to midnight, and periods are counted in dates, never
// in 24-hour steps. Which local date a play falls on comes from a
// time-zone function ([LocalTime]); the device's zone by default.

/// The instant [instant] as wall-clock time in the zone the stats are read
/// in (only its date and time fields are used).
typedef LocalTime = DateTime Function(DateTime instant);

/// The device's zone.
DateTime deviceLocalTime(DateTime instant) => instant.toLocal();

/// The stats screen's three periods (`B-S62` "Week", "Month", "Year").
enum StatsPeriod { week, month, year }

/// A calendar date (no time, no zone), held as midnight UTC so that dates
/// subtract to whole days.
DateTime calendarDate(int year, int month, int day) =>
    DateTime.utc(year, month, day);

/// The calendar date of [wallClock]'s fields.
DateTime calendarDateOf(DateTime wallClock) =>
    calendarDate(wallClock.year, wallClock.month, wallClock.day);

/// One period: its dates from [start] (inclusive) to [end] (exclusive),
/// and its columns: days for a week and a month, months for a year.
final class StatsRange {
  StatsRange._(this.period, this.start, this.end);

  /// The [period] that holds the date of [day] (its year, month and day
  /// fields): a week from Monday, a month from its 1st, a year from
  /// 1 January.
  factory StatsRange.containing(StatsPeriod period, DateTime day) {
    final date = calendarDateOf(day);
    switch (period) {
      case StatsPeriod.week:
        final monday = calendarDate(
          date.year,
          date.month,
          date.day - (date.weekday - DateTime.monday),
        );
        return StatsRange._(
          period,
          monday,
          calendarDate(monday.year, monday.month, monday.day + 7),
        );
      case StatsPeriod.month:
        return StatsRange._(
          period,
          calendarDate(date.year, date.month, 1),
          calendarDate(date.year, date.month + 1, 1),
        );
      case StatsPeriod.year:
        return StatsRange._(
          period,
          calendarDate(date.year, 1, 1),
          calendarDate(date.year + 1, 1, 1),
        );
    }
  }

  final StatsPeriod period;

  /// The first date (midnight UTC, see [calendarDate]).
  final DateTime start;

  /// The date after the last one.
  final DateTime end;

  /// The period before this one (last week, last month, last year).
  StatsRange get previous => StatsRange.containing(
    period,
    calendarDate(start.year, start.month, start.day - 1),
  );

  /// How many columns the chart has: 7 days, the month's days, 12 months.
  int get columnCount => switch (period) {
    StatsPeriod.week || StatsPeriod.month => end.difference(start).inDays,
    StatsPeriod.year => DateTime.monthsPerYear,
  };

  /// The first date of column [index].
  DateTime columnStart(int index) {
    RangeError.checkValidIndex(index, this, 'index', columnCount);
    return switch (period) {
      StatsPeriod.week || StatsPeriod.month => calendarDate(
        start.year,
        start.month,
        start.day + index,
      ),
      StatsPeriod.year => calendarDate(start.year, index + 1, 1),
    };
  }

  /// Whether the calendar date [date] is in this period.
  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);

  /// The column of [date], or null when it is not in this period.
  int? columnOf(DateTime date) {
    if (!contains(date)) return null;
    return switch (period) {
      StatsPeriod.week || StatsPeriod.month => date.difference(start).inDays,
      StatsPeriod.year => date.month - 1,
    };
  }

  /// Instants that surely hold every play of this period and the one
  /// before it, in any zone (a day more on each side than the dates): the
  /// span to read from the history before [ListeningStats.aggregate] picks
  /// the plays by their local date.
  ({DateTime from, DateTime until}) get readSpan {
    final first = previous.start;
    return (
      from: first.subtract(const Duration(days: 2)),
      until: end.add(const Duration(days: 2)),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is StatsRange &&
      other.period == period &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(period, start, end);

  @override
  String toString() => 'StatsRange(${period.name}, $start – $end)';
}

/// The parts of the day `B-S62` draws under "When you listen", by the
/// local hour a play started: morning 05:00–11:59, afternoon 12:00–16:59,
/// evening 17:00–21:59, night 22:00–04:59.
enum DayPart {
  morning,
  afternoon,
  evening,
  night;

  static DayPart ofHour(int hour) {
    if (hour >= 5 && hour < 12) return DayPart.morning;
    if (hour >= 12 && hour < 17) return DayPart.afternoon;
    if (hour >= 17 && hour < 22) return DayPart.evening;
    return DayPart.night;
  }
}

/// An artist and the time listened to them in a period.
final class ArtistListening {
  const ArtistListening(this.name, this.listened);

  /// The artist as the track names it (tag override applied).
  final String name;
  final Duration listened;

  @override
  bool operator ==(Object other) =>
      other is ArtistListening &&
      other.name == name &&
      other.listened == listened;

  @override
  int get hashCode => Object.hash(name, listened);

  @override
  String toString() => 'ArtistListening($name, $listened)';
}

/// A track, how often it was played in a period and for how long.
final class TrackListening {
  const TrackListening(this.track, this.plays, this.listened);

  final Track track;
  final int plays;
  final Duration listened;

  @override
  bool operator ==(Object other) =>
      other is TrackListening &&
      other.track == track &&
      other.plays == plays &&
      other.listened == listened;

  @override
  int get hashCode => Object.hash(track, plays, listened);

  @override
  String toString() => 'TrackListening(${track.id}, $plays, $listened)';
}

/// What the plays of one period add up to (S-62; You's week, S-15).
final class ListeningStats {
  ListeningStats._({
    required this.range,
    required this.listened,
    required this.previousListened,
    required List<Duration> columns,
    required List<Duration> dayParts,
    required List<ArtistListening> topArtists,
    required List<TrackListening> topTracks,
    required this.plays,
    required this.trackCount,
  }) : columns = List.unmodifiable(columns),
       dayParts = List.unmodifiable(dayParts),
       topArtists = List.unmodifiable(topArtists),
       topTracks = List.unmodifiable(topTracks);

  /// How many artists and tracks the lists keep.
  static const int topArtistCount = 3;
  static const int topTrackCount = 5;

  /// Adds up the counted plays of [range] among [plays], each on the date
  /// [localTime] gives its start; the plays of [range]'s previous period
  /// give [previousListened]; the rest are left out. Every play counts
  /// toward the time, also of tracks since removed; only tracks still in
  /// the library rank (top artists by listened time, then name; top tracks
  /// by plays, then listened time, then title and id).
  factory ListeningStats.aggregate({
    required StatsRange range,
    required Iterable<ListenedPlay> plays,
    LocalTime localTime = deviceLocalTime,
  }) {
    final previous = range.previous;
    final columns = List<int>.filled(range.columnCount, 0);
    final parts = List<int>.filled(DayPart.values.length, 0);
    final artists = <String, int>{};
    final tracks = <MediaId, ({Track track, int plays, int ms})>{};
    final played = <MediaId>{};
    var total = 0, before = 0, count = 0;
    for (final play in plays) {
      final local = localTime(play.playedAt);
      final date = calendarDateOf(local);
      final ms = play.listened.inMilliseconds;
      final column = range.columnOf(date);
      if (column == null) {
        if (previous.contains(date)) before += ms;
        continue;
      }
      total += ms;
      count++;
      columns[column] += ms;
      parts[DayPart.ofHour(local.hour).index] += ms;
      played.add(play.trackId);
      final track = play.track;
      if (track == null) continue;
      artists.update(track.artist, (sum) => sum + ms, ifAbsent: () => ms);
      final seen = tracks[track.id];
      tracks[track.id] = (
        track: track,
        plays: (seen?.plays ?? 0) + 1,
        ms: (seen?.ms ?? 0) + ms,
      );
    }

    final topArtists =
        [
          for (final MapEntry(:key, :value) in artists.entries)
            ArtistListening(key, Duration(milliseconds: value)),
        ]..sort((a, b) {
          final byTime = b.listened.compareTo(a.listened);
          return byTime != 0 ? byTime : a.name.compareTo(b.name);
        });
    final topTracks =
        [
          for (final t in tracks.values)
            TrackListening(t.track, t.plays, Duration(milliseconds: t.ms)),
        ]..sort((a, b) {
          var order = b.plays.compareTo(a.plays);
          if (order == 0) order = b.listened.compareTo(a.listened);
          if (order == 0) order = a.track.title.compareTo(b.track.title);
          if (order == 0) order = a.track.id.value.compareTo(b.track.id.value);
          return order;
        });

    Duration ms(int value) => Duration(milliseconds: value);
    return ListeningStats._(
      range: range,
      listened: ms(total),
      previousListened: ms(before),
      columns: [for (final value in columns) ms(value)],
      dayParts: [for (final value in parts) ms(value)],
      topArtists: topArtists.take(topArtistCount).toList(),
      topTracks: topTracks.take(topTrackCount).toList(),
      plays: count,
      trackCount: played.length,
    );
  }

  /// Nothing played in [range].
  factory ListeningStats.empty(StatsRange range) =>
      ListeningStats.aggregate(range: range, plays: const []);

  final StatsRange range;

  /// The whole period.
  final Duration listened;

  /// The whole period before it ("48 min more than last week").
  final Duration previousListened;

  /// The time listened in each column ([StatsRange.columnStart]), oldest
  /// first; they add up to [listened].
  final List<Duration> columns;

  /// The time listened in each [DayPart], by its index.
  final List<Duration> dayParts;

  /// At most [topArtistCount], the most listened first.
  final List<ArtistListening> topArtists;

  /// At most [topTrackCount], the most played first.
  final List<TrackListening> topTracks;

  /// Counted plays in the period.
  final int plays;

  /// Different tracks played in the period (also tracks since removed).
  final int trackCount;

  /// [listened] less [previousListened] (negative: less than before).
  Duration get change => listened - previousListened;

  /// The column listened the longest (the first of equal ones), or null
  /// before anything was played.
  int? get longestColumn {
    int? longest;
    for (var i = 0; i < columns.length; i++) {
      if (columns[i] > Duration.zero &&
          (longest == null || columns[i] > columns[longest])) {
        longest = i;
      }
    }
    return longest;
  }

  @override
  bool operator ==(Object other) =>
      other is ListeningStats &&
      other.range == range &&
      other.listened == listened &&
      other.previousListened == previousListened &&
      other.plays == plays &&
      other.trackCount == trackCount &&
      _same(other.columns, columns) &&
      _same(other.dayParts, dayParts) &&
      _same(other.topArtists, topArtists) &&
      _same(other.topTracks, topTracks);

  @override
  int get hashCode => Object.hash(
    range,
    listened,
    previousListened,
    plays,
    trackCount,
    Object.hashAll(columns),
    Object.hashAll(dayParts),
    Object.hashAll(topArtists),
    Object.hashAll(topTracks),
  );

  static bool _same<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() =>
      'ListeningStats($range, $listened, $plays plays, $trackCount tracks)';
}
