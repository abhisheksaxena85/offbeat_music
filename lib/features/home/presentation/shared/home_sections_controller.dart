import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../library/data/library_providers.dart';
import '../../../library/domain/library_listings.dart';
import 'daily_mixes.dart';
import 'home_controller.dart';
import 'home_moods.dart';

part 'home_sections_controller.g.dart';

// The sections Studio's Home adds (S-10 `B-S10-Home`, WI-031): mood chips,
// daily mixes and the stats teaser. They sit beside the shared Home
// controller (ADR-001: one controller set, two layouts); Simple's layout
// does not watch them, so Simple never pays for them.

/// The start of [time]'s local day.
DateTime startOfDay(DateTime time) => DateTime(time.year, time.month, time.day);

/// The start of [time]'s week: Monday 00:00, local time (ISO 8601 weeks).
DateTime startOfWeek(DateTime time) => DateTime(
  time.year,
  time.month,
  time.day - (time.weekday - DateTime.monday),
);

/// The start of today (local time); changes by itself at midnight while
/// Home is shown, so the mixes and "this week" move on with the day.
@riverpod
DateTime homeDay(Ref ref) {
  final clock = ref.watch(homeClockProvider);
  final now = clock.now();
  final today = startOfDay(now);
  final timer = clock.timer(
    DateTime(today.year, today.month, today.day + 1).difference(now),
    ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
  return today;
}

/// Today's mixes ([dailyMixes]): from every track with its plays before
/// today, so they stay the same all day; a scan that changes the library
/// changes them.
@riverpod
Future<List<DailyMix>> homeDailyMixes(Ref ref) async {
  final day = ref.watch(homeDayProvider);
  final library = await ref.watch(trackPlaysProvider(before: day).future);
  return dailyMixes(library, day);
}

/// The mood chips to show after "For you": the moods at least one of the
/// library's genres fits ([genreFitsMood]), in chip order. None: Home
/// leaves the chip row out.
@riverpod
Future<List<HomeMood>> homeMoods(Ref ref) async {
  final genres = await ref.watch(libraryGenresProvider.future);
  final names = [for (final genre in genres) genre.name];
  return [
    for (final mood in HomeMood.values)
      if (genresForMood(mood, names).isNotEmpty) mood,
  ];
}

/// The stats teaser: listening since Monday 00:00 of this week.
@riverpod
Future<ListeningSummary> homeWeekListening(Ref ref) {
  final week = startOfWeek(ref.watch(homeDayProvider));
  return ref.watch(listeningSinceProvider(week).future);
}
