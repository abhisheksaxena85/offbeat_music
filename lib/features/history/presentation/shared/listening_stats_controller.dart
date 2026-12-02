import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../home/presentation/shared/home_sections_controller.dart';
import '../../../library/data/library_providers.dart';
import '../../domain/listening_stats.dart';

part 'listening_stats_controller.g.dart';

// Listening stats' data (S-62, Studio only; WI-048) and You's week (S-15):
// the period that holds today (Home's day, `homeDayProvider`, so it moves
// on at midnight), aggregated from the counted plays
// (`listenedPlaysProvider` in `features/library`) as they change. You's
// "This week" reads the week from here, so both screens give the same
// totals for the same week.

/// The [period] that holds today, from its plays; follows new plays and a
/// cleared history.
@riverpod
Future<ListeningStats> listeningStats(Ref ref, StatsPeriod period) async {
  final range = StatsRange.containing(period, ref.watch(homeDayProvider));
  final span = range.readSpan;
  final plays = await ref.watch(
    listenedPlaysProvider(from: span.from, until: span.until).future,
  );
  return ListeningStats.aggregate(range: range, plays: plays);
}
