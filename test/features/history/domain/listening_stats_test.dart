// WI-048 AC1: the listening stats aggregation across period boundaries and
// time zones. Pure Dart: each zone is a function from an instant to its
// wall-clock time, so the tests run the same in any machine zone.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/listening_stats.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

/// A zone [offset] from UTC all year.
LocalTime fixedZone(Duration offset) =>
    (instant) => instant.toUtc().add(offset);

/// UTC (the instant's own fields).
final LocalTime utcZone = fixedZone(Duration.zero);

/// A London-like zone in 2026: +01:00 from 29 March 01:00 UTC to 25 October
/// 01:00 UTC, else +00:00.
DateTime londonTime(DateTime instant) {
  final utc = instant.toUtc();
  final summer =
      !utc.isBefore(DateTime.utc(2026, 3, 29, 1)) &&
      utc.isBefore(DateTime.utc(2026, 10, 25, 1));
  return utc.add(Duration(hours: summer ? 1 : 0));
}

const List<String> artists = ['Mira Solanke', 'Juno Varela', 'Riya Fontaine'];

/// Fictional track [n] by [artist].
Track track(int n, {String? artist, String? title}) => Track(
  id: MediaId.mediaStore(1000 + n),
  uri: 'content://media/external/audio/media/${1000 + n}',
  title: title ?? 'Song $n',
  artist: artist ?? artists[n % artists.length],
  artistId: MediaId.mediaStore(1 + n % artists.length),
  album: 'Album ${n ~/ 10}',
  albumId: MediaId.mediaStore(500 + n ~/ 10),
  duration: const Duration(minutes: 4),
  dateAdded: DateTime.utc(2026),
  dateModified: DateTime.utc(2026),
);

/// A play of [of] (or of a removed track [removed]) at the UTC instant
/// [at], [minutes] long.
ListenedPlay play(DateTime at, num minutes, {Track? of, int? removed}) {
  assert(at.isUtc);
  return ListenedPlay(
    trackId: of?.id ?? MediaId.mediaStore(removed ?? 1),
    playedAt: at,
    listened: Duration(seconds: (minutes * 60).round()),
    track: of,
  );
}

Duration min(num minutes) => Duration(seconds: (minutes * 60).round());

List<Duration> mins(List<num> values) => [for (final v in values) min(v)];

ListeningStats stats(
  StatsPeriod period,
  DateTime day,
  List<ListenedPlay> plays, {
  LocalTime? zone,
}) => ListeningStats.aggregate(
  range: StatsRange.containing(period, day),
  plays: plays,
  localTime: zone ?? utcZone,
);

void main() {
  group('StatsRange', () {
    test('a week runs Monday to Monday, from any day in it', () {
      for (var day = 7; day <= 13; day++) {
        final week = StatsRange.containing(
          StatsPeriod.week,
          DateTime(2026, 9, day, 23, 59),
        );
        expect(week.start, DateTime.utc(2026, 9, 7));
        expect(week.end, DateTime.utc(2026, 9, 14));
        expect(week.columnCount, 7);
      }
    });

    test('a week across a month and a year', () {
      final week = StatsRange.containing(
        StatsPeriod.week,
        DateTime(2026, 1, 1),
      );
      expect(week.start, DateTime.utc(2025, 12, 29));
      expect(week.end, DateTime.utc(2026, 1, 5));
      expect(week.columnStart(3), DateTime.utc(2026, 1, 1));
      expect(week.columnOf(DateTime.utc(2025, 12, 31)), 2);
      expect(week.columnOf(DateTime.utc(2026, 1, 4)), 6);
      expect(week.columnOf(DateTime.utc(2026, 1, 5)), isNull);
      expect(week.previous.start, DateTime.utc(2025, 12, 22));
    });

    test('a week with a clock change still has seven whole days', () {
      // London's clocks go back on Sunday 25 October 2026.
      final week = StatsRange.containing(
        StatsPeriod.week,
        DateTime(2026, 10, 25),
      );
      expect(week.start, DateTime.utc(2026, 10, 19));
      expect(week.columnCount, 7);
      expect(week.columnStart(6), DateTime.utc(2026, 10, 25));
    });

    test('a month has its own number of days; leap Februaries have 29', () {
      int days(int year, int month) => StatsRange.containing(
        StatsPeriod.month,
        DateTime(year, month, 15),
      ).columnCount;
      expect(days(2026, 1), 31);
      expect(days(2026, 2), 28);
      expect(days(2028, 2), 29);
      expect(days(2026, 4), 30);
      expect(days(2026, 12), 31);
      final december = StatsRange.containing(
        StatsPeriod.month,
        DateTime(2026, 12, 31, 23, 59),
      );
      expect(december.start, DateTime.utc(2026, 12));
      expect(december.end, DateTime.utc(2027));
      expect(december.columnStart(30), DateTime.utc(2026, 12, 31));
    });

    test("January's previous month is last year's December", () {
      final january = StatsRange.containing(
        StatsPeriod.month,
        DateTime(2027, 1, 3),
      );
      expect(january.previous.start, DateTime.utc(2026, 12));
      expect(january.previous.end, DateTime.utc(2027));
      final march = StatsRange.containing(
        StatsPeriod.month,
        DateTime(2028, 3, 1),
      );
      expect(march.previous.columnCount, 29);
    });

    test('a year has a column per month', () {
      final year = StatsRange.containing(StatsPeriod.year, DateTime(2026, 6));
      expect(year.start, DateTime.utc(2026));
      expect(year.end, DateTime.utc(2027));
      expect(year.columnCount, 12);
      expect(year.columnStart(0), DateTime.utc(2026));
      expect(year.columnStart(11), DateTime.utc(2026, 12));
      expect(year.columnOf(DateTime.utc(2026, 12, 31)), 11);
      expect(year.columnOf(DateTime.utc(2027)), isNull);
      expect(year.previous.start, DateTime.utc(2025));
      expect(() => year.columnStart(12), throwsRangeError);
    });

    test('the span read holds every play of it and the period before, in '
        'any zone', () {
      final week = StatsRange.containing(StatsPeriod.week, DateTime(2026, 9));
      final span = week.readSpan;
      // 14 h either side covers every zone (−12:00 to +14:00).
      expect(
        span.from.isBefore(
          week.previous.start.subtract(const Duration(hours: 14)),
        ),
        isTrue,
      );
      expect(
        span.until.isAfter(week.end.add(const Duration(hours: 12))),
        isTrue,
      );
    });
  });

  group('period edges', () {
    final song = track(0);

    test('the first instant of Monday is this week, the last of Sunday the '
        'week before', () {
      final s = stats(StatsPeriod.week, DateTime(2026, 9, 9), [
        play(DateTime.utc(2026, 9, 7), 3, of: song),
        play(DateTime.utc(2026, 9, 6, 23, 59, 59, 999), 5, of: song),
        play(DateTime.utc(2026, 9, 13, 23, 59, 59, 999), 2, of: song),
        play(DateTime.utc(2026, 9, 14), 7, of: song), // next week
        play(DateTime.utc(2026, 8, 30, 23), 11, of: song), // two weeks ago
      ]);
      expect(s.listened, min(5));
      expect(s.columns, mins([3, 0, 0, 0, 0, 0, 2]));
      expect(s.previousListened, min(5));
      expect(s.plays, 2);
    });

    test('month edges: the 1st 00:00 in, the next 1st out', () {
      final s = stats(StatsPeriod.month, DateTime(2026, 2, 10), [
        play(DateTime.utc(2026, 1, 31, 23, 59), 4, of: song),
        play(DateTime.utc(2026, 2), 1, of: song),
        play(DateTime.utc(2026, 2, 28, 23, 59), 2, of: song),
        play(DateTime.utc(2026, 3), 9, of: song),
      ]);
      expect(s.columns, hasLength(28));
      expect(s.columns.first, min(1));
      expect(s.columns.last, min(2));
      expect(s.listened, min(3));
      expect(s.previousListened, min(4));
    });

    test('year edges: plays by month; last year is the comparison', () {
      final s = stats(StatsPeriod.year, DateTime(2026, 7, 1), [
        play(DateTime.utc(2025, 12, 31, 23, 59), 6, of: song),
        play(DateTime.utc(2026), 1, of: song),
        play(DateTime.utc(2026, 1, 31, 23), 1, of: song),
        play(DateTime.utc(2026, 2, 1), 2, of: song),
        play(DateTime.utc(2026, 12, 31, 23, 59, 59), 3, of: song),
        play(DateTime.utc(2027), 50, of: song),
      ]);
      expect(s.columns, mins([2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3]));
      expect(s.listened, min(7));
      expect(s.previousListened, min(6));
      expect(s.change, min(1));
    });
  });

  group('time zones', () {
    final song = track(0);

    test('the same instant falls on a different day, week, month and year '
        'by zone', () {
      // 31 December 2026 20:30 UTC: Friday 1 January 2027 02:00 in India,
      // still Thursday 31 December in UTC and New York.
      final instant = DateTime.utc(2026, 12, 31, 20, 30);
      final plays = [play(instant, 10, of: song)];
      final india = fixedZone(const Duration(hours: 5, minutes: 30));
      final newYork = fixedZone(const Duration(hours: -5));

      final indiaWeek = stats(
        StatsPeriod.week,
        DateTime(2027, 1, 1),
        plays,
        zone: india,
      );
      expect(indiaWeek.columns[4], min(10)); // Friday
      expect(indiaWeek.dayParts[DayPart.night.index], min(10)); // 02:00

      final utcWeek = stats(StatsPeriod.week, DateTime(2026, 12, 31), plays);
      expect(utcWeek.columns[3], min(10)); // Thursday
      expect(utcWeek.dayParts[DayPart.evening.index], min(10)); // 20:30

      final nyYear = stats(
        StatsPeriod.year,
        DateTime(2026, 12, 31),
        plays,
        zone: newYork,
      );
      expect(nyYear.columns[11], min(10)); // December 2026, 15:30
      expect(nyYear.dayParts[DayPart.afternoon.index], min(10));
      final indiaYear = stats(
        StatsPeriod.year,
        DateTime(2027, 1, 1),
        plays,
        zone: india,
      );
      expect(indiaYear.columns[0], min(10)); // January 2027
      expect(indiaYear.previousListened, Duration.zero);
      final indiaLastYear = stats(
        StatsPeriod.year,
        DateTime(2026, 6, 1),
        plays,
        zone: india,
      );
      expect(indiaLastYear.listened, Duration.zero);
    });

    test('a zone ahead of UTC: the first minutes of Monday local are UTC '
        'Sunday, and count in the new week', () {
      final tokyo = fixedZone(const Duration(hours: 9));
      final s = stats(StatsPeriod.week, DateTime(2026, 9, 7), [
        play(DateTime.utc(2026, 9, 6, 15), 4, of: song), // Mon 00:00 Tokyo
        play(DateTime.utc(2026, 9, 6, 14, 59), 6, of: song), // Sun 23:59
      ], zone: tokyo);
      expect(s.columns.first, min(4));
      expect(s.listened, min(4));
      expect(s.previousListened, min(6));
    });

    test('a zone behind UTC: the last hours of Sunday local are UTC '
        'Monday, and stay in the week', () {
      final losAngeles = fixedZone(const Duration(hours: -7));
      final s = stats(StatsPeriod.week, DateTime(2026, 9, 9), [
        play(DateTime.utc(2026, 9, 14, 6, 59), 8, of: song), // Sun 23:59
        play(DateTime.utc(2026, 9, 14, 7), 3, of: song), // next Monday
      ], zone: losAngeles);
      expect(s.columns.last, min(8));
      expect(s.listened, min(8));
    });

    test('the day the clocks go back has 25 hours, all in one column', () {
      final s = stats(StatsPeriod.week, DateTime(2026, 10, 25), [
        // 00:30 BST on Sunday 25 October (Saturday 23:30 UTC).
        play(DateTime.utc(2026, 10, 24, 23, 30), 2, of: song),
        // 01:30 BST, then 01:30 GMT an hour later: both Sunday.
        play(DateTime.utc(2026, 10, 25, 0, 30), 3, of: song),
        play(DateTime.utc(2026, 10, 25, 1, 30), 4, of: song),
        // 23:30 GMT Sunday: still Sunday.
        play(DateTime.utc(2026, 10, 25, 23, 30), 5, of: song),
        // Saturday 23:30 BST (22:30 UTC).
        play(DateTime.utc(2026, 10, 24, 22, 30), 1, of: song),
      ], zone: londonTime);
      expect(s.columns, mins([0, 0, 0, 0, 0, 1, 14]));
      expect(s.dayParts[DayPart.night.index], min(15));
    });

    test('the day the clocks go forward has 23 hours, all in one column', () {
      final s = stats(StatsPeriod.week, DateTime(2026, 3, 29), [
        play(DateTime.utc(2026, 3, 28, 23, 59), 1, of: song), // Sat GMT
        play(DateTime.utc(2026, 3, 29, 0, 30), 2, of: song), // Sun 00:30 GMT
        play(DateTime.utc(2026, 3, 29, 1, 30), 3, of: song), // Sun 02:30 BST
        play(DateTime.utc(2026, 3, 29, 22, 59), 4, of: song), // Sun 23:59 BST
        play(DateTime.utc(2026, 3, 29, 23), 9, of: song), // Mon 00:00 BST
      ], zone: londonTime);
      expect(s.columns, mins([0, 0, 0, 0, 0, 1, 9]));
      expect(s.listened, min(10));
    });

    test('the device zone is the default', () {
      final local = DateTime(2026, 9, 9, 10);
      final s = ListeningStats.aggregate(
        range: StatsRange.containing(StatsPeriod.week, local),
        plays: [play(local.toUtc(), 5, of: song)],
      );
      expect(s.columns[2], min(5));
      expect(s.dayParts[DayPart.morning.index], min(5));
    });
  });

  group('totals and rankings', () {
    final mira1 = track(0), juno = track(1), riya = track(2);
    final mira2 = track(3, title: 'A song');
    final wednesday = DateTime.utc(2026, 9, 9, 10);
    DateTime at(int minutes) => wednesday.add(Duration(minutes: minutes));

    test('nothing played: zeros, no lists, no longest column', () {
      final s = stats(StatsPeriod.week, wednesday, const []);
      expect(s, ListeningStats.empty(s.range));
      expect(s.listened, Duration.zero);
      expect(s.columns, List.filled(7, Duration.zero));
      expect(s.dayParts, List.filled(4, Duration.zero));
      expect(s.topArtists, isEmpty);
      expect(s.topTracks, isEmpty);
      expect(s.plays, 0);
      expect(s.trackCount, 0);
      expect(s.longestColumn, isNull);
    });

    test('the columns add up to the total; minutes are what was heard', () {
      final s = stats(StatsPeriod.week, wednesday, [
        play(DateTime.utc(2026, 9, 7, 9), 30.5, of: mira1),
        play(DateTime.utc(2026, 9, 12, 18), 96, of: juno),
        play(DateTime.utc(2026, 9, 12, 19), 0.25, of: juno),
        play(DateTime.utc(2026, 9, 13, 8), 19, of: riya),
      ]);
      expect(s.columns.fold(Duration.zero, (sum, d) => sum + d), s.listened);
      expect(s.listened, min(145.75));
      expect(s.longestColumn, 5); // Saturday
      expect(s.plays, 4);
      expect(s.trackCount, 3);
    });

    test('top artists by listened time, then name; at most three', () {
      final fourth = track(4, artist: 'Ana Ortiz');
      final s = stats(StatsPeriod.week, wednesday, [
        play(at(0), 10, of: mira1),
        play(at(1), 5, of: mira2),
        play(at(2), 12, of: juno),
        play(at(3), 3, of: riya),
        play(at(4), 3, of: fourth),
      ]);
      expect(s.topArtists, [
        ArtistListening('Mira Solanke', min(15)),
        ArtistListening('Juno Varela', min(12)),
        ArtistListening('Ana Ortiz', min(3)), // before Riya on the tie
      ]);
    });

    test('top tracks by plays, then listened time, then title; at most '
        'five', () {
      final s = stats(StatsPeriod.week, wednesday, [
        for (var i = 0; i < 3; i++) play(at(i), 1, of: riya),
        play(at(10), 4, of: juno),
        play(at(11), 4, of: juno),
        play(at(12), 6, of: mira1),
        play(at(13), 2, of: mira1),
        play(at(20), 2, of: mira2),
        for (var n = 5; n < 9; n++) play(at(20 + n), 1, of: track(n)),
      ]);
      expect(
        [for (final t in s.topTracks) (t.track.id, t.plays)],
        [
          (riya.id, 3),
          (mira1.id, 2), // 8 min, as Juno's: then by title,
          (juno.id, 2), // "Song 0" before "Song 1".
          (mira2.id, 1), // 2 min
          (track(5).id, 1), // 1 min, "Song 5" first of the four
        ],
      );
      expect(s.topTracks.first.listened, min(3));
      expect(s.trackCount, 8);
    });

    test('removed tracks count toward the time, plays and track count, but '
        'are not ranked', () {
      final s = stats(StatsPeriod.week, wednesday, [
        play(at(0), 60, removed: 99),
        play(at(5), 60, removed: 99),
        play(at(10), 2, of: juno),
      ]);
      expect(s.listened, min(122));
      expect(s.plays, 3);
      expect(s.trackCount, 2);
      expect(s.topArtists, [ArtistListening('Juno Varela', min(2))]);
      expect(s.topTracks.single.track, juno);
    });

    test('parts of the day by the local hour a play started', () {
      DateTime hour(int h, [int m = 0]) => DateTime.utc(2026, 9, 9, h, m);
      final s = stats(StatsPeriod.week, wednesday, [
        play(hour(4, 59), 1, of: juno), // night
        play(hour(5), 2, of: juno), // morning
        play(hour(11, 59), 4, of: juno), // morning
        play(hour(12), 8, of: juno), // afternoon
        play(hour(16, 59), 16, of: juno), // afternoon
        play(hour(17), 32, of: juno), // evening
        play(hour(21, 59), 64, of: juno), // evening
        play(hour(22), 128, of: juno), // night
      ]);
      expect(s.dayParts, mins([6, 24, 96, 129]));
      expect(DayPart.ofHour(0), DayPart.night);
      expect(DayPart.ofHour(23), DayPart.night);
    });

    test('change against the period before, up or down', () {
      final up = stats(StatsPeriod.week, wednesday, [
        play(DateTime.utc(2026, 9, 1), 10, of: juno),
        play(at(0), 58, of: juno),
      ]);
      expect(up.change, min(48));
      final down = stats(StatsPeriod.week, wednesday, [
        play(DateTime.utc(2026, 9, 1), 30, of: juno),
        play(at(0), 10, of: juno),
      ]);
      expect(down.change, -min(20));
    });

    test('the longest column is the first of equal ones', () {
      final s = stats(StatsPeriod.week, wednesday, [
        play(DateTime.utc(2026, 9, 8), 5, of: juno),
        play(DateTime.utc(2026, 9, 10), 5, of: juno),
      ]);
      expect(s.longestColumn, 1);
    });
  });
}
