// WI-031: the sections Studio's Home adds, on the seeded library of WI-023
// (240 fictional tracks in Indie, Jazz, Ambient and Folk, one album
// untagged, plays in June 2026): today's mixes (the same all day, new
// after midnight), the mood chips the library's genres allow, and this
// week's listening. The clock is fake.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/home/presentation/shared/daily_mixes.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_controller.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_moods.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_sections_controller.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';

import '../../../library/data/seeded_library.dart';
import '../../../player/support/fake_timers.dart';

void main() {
  group('day and week', () {
    test('the start of the day, local time', () {
      expect(
        startOfDay(DateTime(2026, 12, 1, 23, 59, 59)),
        DateTime(2026, 12, 1),
      );
      expect(startOfDay(DateTime(2026, 12, 1)), DateTime(2026, 12, 1));
    });

    test('weeks start on Monday 00:00', () {
      // 2026-11-30 is a Monday.
      expect(startOfWeek(DateTime(2026, 11, 30)), DateTime(2026, 11, 30));
      expect(startOfWeek(DateTime(2026, 12, 1, 9)), DateTime(2026, 11, 30));
      expect(
        startOfWeek(DateTime(2026, 12, 6, 23, 59)),
        DateTime(2026, 11, 30),
      );
      expect(startOfWeek(DateTime(2026, 12, 7)), DateTime(2026, 12, 7));
      // Across a month and a year.
      expect(startOfWeek(DateTime(2027, 1, 2)), DateTime(2026, 12, 28));
    });
  });

  late AppDatabase db;
  late FakeTimers timers;
  late DateTime clockStart;
  late ProviderContainer container;

  setUp(() async {
    db = await openSeededLibrary();
    timers = FakeTimers();
    clockStart = DateTime(2026, 12, 1, 11, 30); // a Tuesday
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        homeClockProvider.overrideWithValue(
          HomeClock(now: () => clockStart.add(timers.now), timer: timers.start),
        ),
      ],
      retry: (_, _) => null,
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// Keeps [provider] alive as a screen does and returns its next value
  /// that [matching] accepts.
  Future<T> valueOf<T>(
    ProviderListenable<AsyncValue<T>> provider, [
    bool Function(T value)? matching,
  ]) async {
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    for (var i = 0; i < 200; i++) {
      final value = sub.read().value;
      if (value != null && (matching == null || matching(value))) {
        return value;
      }
      await pumpEventQueue();
    }
    fail('no matching value of $provider');
  }

  Future<void> playNow(String trackId, {int ms = 60000}) => db
      .into(db.playEvents)
      .insert(
        PlayEventsCompanion.insert(
          trackId: trackId,
          playedAt: clockStart.add(timers.now),
          listenedMs: ms,
        ),
      );

  group('home day', () {
    test('today, and the next day from midnight on', () async {
      final sub = container.listen(homeDayProvider, (_, _) {});
      addTearDown(sub.close);
      expect(sub.read(), DateTime(2026, 12, 1));
      expect(timers.active, 1);

      await timers.elapse(const Duration(hours: 12, minutes: 29)); // 23:59
      expect(sub.read(), DateTime(2026, 12, 1));

      await timers.elapse(const Duration(minutes: 1)); // 00:00
      expect(sub.read(), DateTime(2026, 12, 2));
      expect(timers.active, 1); // waiting for the next midnight
    });

    test('the timer stops with Home', () async {
      final sub = container.listen(homeDayProvider, (_, _) {});
      expect(timers.active, 1);

      sub.close();
      await timers.elapse(Duration.zero);
      expect(timers.active, 0);
    });
  });

  group('daily mixes', () {
    test("today's mixes of the library, with plays before today", () async {
      final mixes = await valueOf(homeDailyMixesProvider);
      final library = await DriftLibraryListings(db)
          .trackPlays(before: DateTime(2026, 12, 1))
          .first;

      expect(mixes, dailyMixes(library, DateTime(2026, 12, 1)));
      // Four genres of 50–60 tracks, then two library mixes.
      expect(mixes, hasLength(6));
      expect(
        mixes.take(4).map((m) => m.kind).whereType<GenreMixKind>(),
        hasLength(4),
      );
    });

    test('playing today does not change them; the next day does', () async {
      final morning = await valueOf(homeDailyMixesProvider);
      final pick = morning.first.tracks.last;
      for (var i = 0; i < 20; i++) {
        await playNow(pick.id.value);
      }
      await pumpEventQueue();
      expect(await valueOf(homeDailyMixesProvider), morning);

      await timers.elapse(const Duration(hours: 12, minutes: 30)); // 00:00
      final tomorrow = await valueOf(
        homeDailyMixesProvider,
        (mixes) => mixes != morning,
      );
      final library = await DriftLibraryListings(db)
          .trackPlays(before: DateTime(2026, 12, 2))
          .first;
      expect(tomorrow, dailyMixes(library, DateTime(2026, 12, 2)));
      expect(
        library.singleWhere((e) => e.track.id == pick.id).plays,
        20,
        reason: "yesterday's plays count from today on",
      );
    });

    test('a library under 30 tracks has none', () async {
      await db.delete(db.tracks).go();

      expect(await valueOf(homeDailyMixesProvider, (m) => m.isEmpty), isEmpty);
    });
  });

  group('moods', () {
    test("the moods the library's genres fit, in chip order", () async {
      // Indie → Commute; Jazz, Folk → Unwind; Ambient → Focus.
      expect(await valueOf(homeMoodsProvider), [
        HomeMood.focus,
        HomeMood.unwind,
        HomeMood.commute,
      ]);
    });

    test('follow the genres', () async {
      await valueOf(homeMoodsProvider);
      await db
          .into(db.genres)
          .insert(GenresCompanion.insert(name: 'Drum & Bass', trackCount: 3));

      expect(
        await valueOf(homeMoodsProvider, (m) => m.length == 4),
        HomeMood.values,
      );

      await db.delete(db.genres).go();
      expect(await valueOf(homeMoodsProvider, (m) => m.isEmpty), isEmpty);
    });
  });

  group('this week', () {
    test('nothing yet this week', () async {
      expect(await valueOf(homeWeekListeningProvider), ListeningSummary.none);
    });

    test('plays since Monday, and the artist listened to most', () async {
      await playNow(seedTrackId(0, 0).value, ms: 3 * 60000);
      await playNow(seedTrackId(3, 0).value, ms: 2 * 60000);

      expect(
        await valueOf(
          homeWeekListeningProvider,
          (w) => w.listened == const Duration(minutes: 5),
        ),
        ListeningSummary(const Duration(minutes: 5), seedArtists[0]),
      );
    });

    test('a new week starts on Monday', () async {
      await playNow(seedTrackId(0, 0).value);
      await valueOf(
        homeWeekListeningProvider,
        (w) => w.listened.inMinutes == 1,
      );

      // Tuesday 11:30 → Monday 00:00.
      await timers.elapse(const Duration(days: 5, hours: 12, minutes: 30));
      expect(
        await valueOf(
          homeWeekListeningProvider,
          (w) => w.listened == Duration.zero,
        ),
        ListeningSummary.none,
      );
    });
  });
}
