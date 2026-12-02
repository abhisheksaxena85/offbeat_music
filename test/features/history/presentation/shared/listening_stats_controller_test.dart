// WI-048: Listening stats' provider is the one source of You's week (and
// agrees with Studio Home's teaser); clearing History empties both.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/history/data/history_providers.dart';
import 'package:offbeat_music/features/history/domain/listening_stats.dart';
import 'package:offbeat_music/features/history/presentation/shared/listening_stats_controller.dart';
import 'package:offbeat_music/features/history/presentation/shared/you_controller.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_sections_controller.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import '../../../library/data/seeded_library.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  /// Wednesday 9 September 2026, local: the week began Monday the 7th.
  final today = DateTime(2026, 9, 9);

  setUp(() async {
    db = await openSeededLibrary();
    container = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        homeDayProvider.overrideWithValue(today),
      ],
    );
  });
  tearDown(() => db.close());

  /// Records a play of [track] at [at] (local), [minutes] long.
  Future<void> play(DateTime at, int minutes, [MediaId? track]) => container
      .read(playEventRepositoryProvider)
      .record(
        trackId: track ?? seedTrackId(0, 0),
        playedAt: at,
        listened: Duration(minutes: minutes),
      );

  /// The stats of [period], kept listened to (the providers are
  /// auto-dispose).
  Future<ListeningStats> statsOf(StatsPeriod period) {
    container.listen(listeningStatsProvider(period), (_, _) {});
    return container.read(listeningStatsProvider(period).future);
  }

  Future<ListeningSummary> teaser() {
    container.listen(homeWeekListeningProvider, (_, _) {});
    return container.read(homeWeekListeningProvider.future);
  }

  Future<YouWeek> youWeek() {
    container.listen(youWeekProvider, (_, _) {});
    return container.read(youWeekProvider.future);
  }

  Future<void> playTheWeek() async {
    await play(DateTime(2026, 9, 6, 23, 59), 300); // Sunday before
    await play(DateTime(2026, 9, 7), 30); // Monday 00:00
    await play(DateTime(2026, 9, 8, 20), 45, seedTrackId(3, 1));
    await play(DateTime(2026, 9, 8, 21), 15, seedTrackId(3, 1));
    await play(DateTime(2026, 9, 9, 8), 15, MediaId.parse('ms:99999'));
    await play(DateTime(2026, 9, 13, 23, 59), 20); // Sunday
  }

  test("the week is today's, from Monday; month and year too", () async {
    expect(
      (await statsOf(StatsPeriod.week)).range,
      StatsRange.containing(StatsPeriod.week, today),
    );
    expect(
      (await statsOf(StatsPeriod.week)).range.start,
      DateTime.utc(2026, 9, 7),
    );
    expect((await statsOf(StatsPeriod.month)).range.columnCount, 30);
    expect((await statsOf(StatsPeriod.year)).range.columnCount, 12);
  });

  test("You's week and the stats' week give the same totals, day by day "
      '(one source); the teaser agrees', () async {
    await playTheWeek();
    final week = await statsOf(StatsPeriod.week);
    final you = await youWeek();
    final home = await teaser();

    expect(week.listened, const Duration(minutes: 125));
    expect(you.listened, week.listened);
    expect(you.days, week.columns);
    expect(you.start, DateTime(2026, 9, 7));
    expect(you.longestDay, week.longestColumn);
    expect(home.listened, week.listened);
    expect(home.topArtist, week.topArtists.first.name);
    expect(week.previousListened, const Duration(minutes: 300));
    expect(week.plays, 5);
    expect(week.trackCount, 3);
  });

  test('new plays show at once in the stats and in You', () async {
    final stats = <Duration>[];
    container.listen(listeningStatsProvider(StatsPeriod.week), (_, next) {
      if (next.hasValue) stats.add(next.value!.listened);
    }, fireImmediately: true);
    final you = <Duration>[];
    container.listen(youWeekProvider, (_, next) {
      if (next.hasValue) you.add(next.value!.listened);
    }, fireImmediately: true);
    await pumpEventQueue();
    await play(DateTime(2026, 9, 9, 7), 12);
    await pumpEventQueue();
    expect(stats.first, Duration.zero);
    expect(stats.last, const Duration(minutes: 12));
    expect(you.first, Duration.zero);
    expect(you.last, const Duration(minutes: 12));
  });

  test('Clear history (WI-045) empties the stats of every period and '
      "You's week", () async {
    await playTheWeek();
    await play(DateTime(2026, 2, 1, 12), 60); // this year
    for (final period in StatsPeriod.values) {
      container.listen(listeningStatsProvider(period), (_, _) {});
    }
    container.listen(youWeekProvider, (_, _) {});
    expect((await statsOf(StatsPeriod.year)).listened, isNot(Duration.zero));

    await container.read(playEventRepositoryProvider).clear();
    await pumpEventQueue();

    for (final period in StatsPeriod.values) {
      final s = await statsOf(period);
      expect(s, ListeningStats.empty(s.range), reason: period.name);
    }
    final you = await youWeek();
    expect(you.listened, Duration.zero);
    expect(you.longestDay, isNull);
  });
}
