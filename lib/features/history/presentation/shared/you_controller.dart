import 'package:flutter/foundation.dart' show listEquals;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/listening_stats.dart';
import 'listening_stats_controller.dart';

part 'you_controller.g.dart';

// You's data (S-15, Studio only; WI-040): this week's listening, day by
// day. The week starts Monday 00:00 local time, as Studio Home's stats
// teaser counts it (`startOfWeek`), and moves on at midnight with Home's
// day (`homeDayProvider`). WI-048: read from Listening stats' week
// (`listeningStatsProvider`), one source for both screens.

/// This week's listening (You's "This week" card).
final class YouWeek {
  YouWeek(this.start, List<Duration> days)
    : assert(days.length == DateTime.daysPerWeek),
      days = List.unmodifiable(days);

  /// Monday 00:00, local time.
  final DateTime start;

  /// The time listened each day, Monday first.
  final List<Duration> days;

  /// The whole week.
  Duration get listened => days.fold(Duration.zero, (sum, day) => sum + day);

  /// The day listened the longest (0 = Monday; the first of equal days),
  /// or null before anything was played this week.
  int? get longestDay {
    int? longest;
    for (var i = 0; i < days.length; i++) {
      if (days[i] > Duration.zero &&
          (longest == null || days[i] > days[longest])) {
        longest = i;
      }
    }
    return longest;
  }

  @override
  bool operator ==(Object other) =>
      other is YouWeek && other.start == start && listEquals(other.days, days);

  @override
  int get hashCode => Object.hash(start, Object.hashAll(days));

  @override
  String toString() => 'YouWeek($start, $days)';
}

/// This week's listening, day by day; follows new plays. The same week,
/// the same totals as Listening stats' "Week" (WI-048).
@riverpod
Future<YouWeek> youWeek(Ref ref) async {
  final week = await ref.watch(listeningStatsProvider(StatsPeriod.week).future);
  final monday = week.range.start;
  return YouWeek(DateTime(monday.year, monday.month, monday.day), week.columns);
}
