// WI-048 (session 3): Listening stats (S-62) on the seeded library: the
// artboard's copy, the totals You shows too, picking a day, the periods,
// the chart as a screen reader reads it, nothing played, a cleared
// history, Back, and the layout at both sizes and text scales.
// BUG-022: a song with no artist tag (stored blank) reads "Unknown artist"
// in Top artists and in Top songs' screen-reader values.
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/stored_date_time.dart';
import 'package:offbeat_music/features/history/data/history_providers.dart';
import 'package:offbeat_music/features/history/presentation/shared/listening_stats_page.dart';
import 'package:offbeat_music/features/history/presentation/shared/you_page.dart';
import 'package:offbeat_music/features/history/presentation/studio/listening_stats_view.dart';
import 'package:offbeat_music/features/history/presentation/studio/stats_charts.dart';
import 'package:offbeat_music/features/history/presentation/studio/you_view.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_sections_controller.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../library/data/seeded_library.dart';
import '../../library/presentation/library_app.dart';

/// Wednesday 9 September 2026, 10:00 local: the week began Monday the 7th.
final DateTime _wednesday = DateTime(2026, 9, 9, 10);

Finder _inStats(Finder finder) =>
    find.descendant(of: find.byType(ListeningStatsView), matching: finder);

Future<LibraryApp> _launch(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.app.homeStart = _wednesday;
  s.container.invalidate(homeDayProvider);
  return s;
}

/// Opens S-62 below the You tab.
Future<LibraryApp> _openStats(WidgetTester tester) async {
  final s = await _launch(tester);
  s.router.go(ShellScreens.listeningStats.locationUnder(YouPage.location));
  await s.settleData();
  expect(find.byType(ListeningStatsPage), findsOneWidget);
  return s;
}

/// Records a play of [track] at [at] (local), [minutes] long.
Future<void> _play(
  LibraryApp s,
  DateTime at,
  int minutes,
  MediaId track,
) async {
  await s.tester.runAsync(
    () => s.db
        .into(s.db.playEvents)
        .insert(
          PlayEventsCompanion.insert(
            trackId: track.value,
            playedAt: storedDateTime(at),
            listenedMs: minutes * 60000,
            sourceKind: const Value(null),
          ),
        ),
  );
  await s.settleData();
}

final MediaId _first = seedTrackId(0, 0);
final MediaId _second = seedTrackId(3, 1);

/// Last Sunday 30 min; Monday 09:00 an hour of [_first]; Tuesday 20:00
/// 45 min and 23:00 30 min of [_second]: 2 hr 15 min this week.
Future<void> _playTheWeek(LibraryApp s) async {
  await _play(s, DateTime(2026, 9, 6, 22), 30, _first);
  await _play(s, DateTime(2026, 9, 7, 9), 60, _first);
  await _play(s, DateTime(2026, 9, 8, 20), 45, _second);
  await _play(s, DateTime(2026, 9, 8, 23), 30, _second);
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: _inStats(find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
}

Future<void> _tapColumn(WidgetTester tester, int index) async {
  await tester.tapAt(
    tester.getCenter(find.byKey(ValueKey('stats-column-node-$index'))),
  );
  await tester.pumpAndSettle();
}

String _hero(WidgetTester tester) =>
    '${tester.widget<Text>(find.byKey(const ValueKey('stats-hero-label'))).data}: '
    '${tester.widget<Text>(find.byKey(const ValueKey('stats-hero-value'))).data}';

void main() {
  testWidgets('You\'s week card opens it; the artboard\'s copy with the '
      'library\'s artists and songs', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _launch(tester);
    await _playTheWeek(s);
    s.router.go(YouPage.location);
    await s.settleData();
    await tester.tap(find.byType(YouWeekCard));
    await s.settleData();
    expect(find.byType(ListeningStatsPage), findsOneWidget);

    expect(_inStats(find.text('Listening stats')), findsOneWidget);
    for (final period in ['Week', 'Month', 'Year']) {
      expect(_inStats(find.text(period)), findsOneWidget);
    }
    expect(_hero(tester), 'This week: 2 hr 15 min');
    expect(find.text('1 hr 45 min more than last week'), findsOneWidget);
    // The longest day's time over its column.
    expect(_inStats(find.text('1 hr 15 min')), findsWidgets);

    await _scrollTo(tester, find.text('Top artists'));
    expect(find.text(seedTrack(0, 0).artist), findsOneWidget);
    expect(find.text(seedTrack(3, 1).artist), findsOneWidget);
    await _scrollTo(tester, find.text('Top songs'));
    expect(find.text('2 songs played'), findsOneWidget);
    expect(find.text(seedTrack(3, 1).title), findsOneWidget);
    expect(find.text('2 plays'), findsOneWidget);
    expect(find.text('1 play'), findsOneWidget);
    await _scrollTo(tester, find.text('Night'));
    expect(find.text('When you listen'), findsOneWidget);
    // Morning 60, evening 45, night 30 of 135 minutes.
    for (final (part, percent) in [
      ('Morning', '45%'),
      ('Afternoon', '0%'),
      ('Evening', '33%'),
      ('Night', '22%'),
    ]) {
      expect(
        find.bySemanticsLabel('$part, $percent'),
        findsOneWidget,
        reason: part,
      );
    }
    // Ranked bars in order: the songs by plays.
    final bars = tester
        .widgetList<StatsRankedBar>(find.byType(StatsRankedBar))
        .map((bar) => bar.label)
        .toList();
    expect(
      bars.indexOf(seedTrack(3, 1).title),
      lessThan(bars.indexOf(seedTrack(0, 0).title)),
    );
  });

  testWidgets('You and Listening stats give the same total for the week', (
    tester,
  ) async {
    final s = await _launch(tester);
    await _playTheWeek(s);
    s.router.go(YouPage.location);
    await s.settleData();
    expect(
      find.descendant(
        of: find.byType(YouWeekCard),
        matching: find.text('2 hr 15 min'),
      ),
      findsOneWidget,
    );
    unawaited(
      s.router.push(
        ShellScreens.listeningStats.locationUnder(YouPage.location),
      ),
    );
    await s.settleData();
    expect(_hero(tester), 'This week: 2 hr 15 min');
  });

  testWidgets('a picked day shows its own time; picked again, the week', (
    tester,
  ) async {
    final s = await _openStats(tester);
    await _playTheWeek(s);
    await _tapColumn(tester, 0);
    expect(_hero(tester), 'Monday: 1 hr');
    await _tapColumn(tester, 1);
    expect(_hero(tester), 'Tuesday: 1 hr 15 min');
    await _tapColumn(tester, 1);
    expect(_hero(tester), 'This week: 2 hr 15 min');
  });

  testWidgets('Month and Year: their own totals, columns and comparison', (
    tester,
  ) async {
    final s = await _openStats(tester);
    await _playTheWeek(s);
    await _tapColumn(tester, 1); // a pick goes with the period
    await tester.tap(_inStats(find.text('Month')));
    await s.settleData();
    // Sunday 6 September is in the month, not in the week.
    expect(_hero(tester), 'This month: 2 hr 45 min');
    expect(find.text('2 hr 45 min more than last month'), findsOneWidget);
    final month = tester.widget<StatsColumnChart>(
      find.byType(StatsColumnChart),
    );
    expect(month.columns, hasLength(30));
    expect([for (final c in month.columns) c.label].where((l) => l != ''), [
      '1',
      '8',
      '15',
      '22',
      '29',
    ]);
    await _tapColumn(tester, 7);
    expect(_hero(tester), '8 September: 1 hr 15 min');

    await tester.tap(_inStats(find.text('Year')));
    await s.settleData();
    // The seeded library's own plays (June 2026) are this year's too.
    expect(_hero(tester), 'This year: 3 hr 4 min');
    expect(
      tester.widget<StatsColumnChart>(find.byType(StatsColumnChart)).columns,
      hasLength(12),
    );
    expect(find.text('3 hr 4 min more than last year'), findsOneWidget);
  });

  testWidgets('BUG-022: a song with no artist tag reads "Unknown artist" in '
      'Top artists and Top songs', (tester) async {
    final semantics = tester.ensureSemantics();
    final s = await _launch(tester);
    // [_second] loses its artist tag: stored blank.
    await tester.runAsync(
      () => (s.db.update(s.db.tracks)..where((t) => t.id.equals(_second.value)))
          .write(const TracksCompanion(artist: Value(''))),
    );
    s.router.go(ShellScreens.listeningStats.locationUnder(YouPage.location));
    await s.settleData();
    await _playTheWeek(s);

    await _scrollTo(tester, find.text('Top artists'));
    final artists = [
      for (final bar in tester.widgetList<StatsRankedBar>(
        _inStats(find.byType(StatsRankedBar)),
      ))
        bar,
    ];
    // Top artists: [_second]'s 1 hr 15 min, then [_first]'s 1 hr.
    expect(artists[0].label, 'Unknown artist');
    expect(artists[1].label, seedTrack(0, 0).artist);

    await _scrollTo(tester, find.text('Top songs'));
    final song = tester.widget<StatsRankedBar>(
      find.ancestor(
        of: find.text(seedTrack(3, 1).title),
        matching: find.byType(StatsRankedBar),
      ),
    );
    expect(song.semanticValue, 'Unknown artist, 2 plays');
    expect(
      find.bySemanticsLabel(
        '${seedTrack(3, 1).title}, Unknown artist, 2 plays',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r', , ')), findsNothing);
    for (final bar in tester.widgetList<StatsRankedBar>(
      _inStats(find.byType(StatsRankedBar)),
    )) {
      expect(bar.label.trim(), isNotEmpty);
      expect(bar.semanticValue ?? bar.valueText, isNot(startsWith(',')));
    }
    semantics.dispose();
  });

  testWidgets('the chart reads as a table: what it shows, then a cell per '
      'day with its time', (tester) async {
    final semantics = tester.ensureSemantics();
    final s = await _openStats(tester);
    await _playTheWeek(s);
    expect(
      find.bySemanticsLabel(
        'Listening per day this week. Tuesday was the longest at '
        '1 hr 15 min.',
      ),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('stats-column-node-1'))),
      matchesSemantics(label: 'Tuesday, 1 hr 15 min', hasSelectedState: true),
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('stats-column-node-2'))),
      matchesSemantics(label: 'Wednesday, 0 min', hasSelectedState: true),
    );
    semantics.dispose();
  });

  testWidgets('nothing played: 0 min, "Nothing played yet", no lists', (
    tester,
  ) async {
    await _openStats(tester);
    expect(_hero(tester), 'This week: 0 min');
    expect(find.text('Nothing played yet'), findsOneWidget);
    expect(
      find.text(
        'Play some music and your top artists, songs and times show up '
        'here.',
      ),
      findsOneWidget,
    );
    expect(find.text('Top artists'), findsNothing);
    expect(find.text('When you listen'), findsNothing);
    expect(find.text('10 min'), findsOneWidget); // the grid's top
  });

  testWidgets('a cleared history empties it at once', (tester) async {
    final s = await _openStats(tester);
    await _playTheWeek(s);
    expect(_hero(tester), 'This week: 2 hr 15 min');
    await tester.runAsync(
      () => s.container.read(playEventRepositoryProvider).clear(),
    );
    await s.settleData();
    expect(_hero(tester), 'This week: 0 min');
    expect(find.text('Nothing played yet'), findsOneWidget);
  });

  testWidgets('Back returns to You', (tester) async {
    final s = await _launch(tester);
    s.router.go(YouPage.location);
    await s.settleData();
    unawaited(
      s.router.push(
        ShellScreens.listeningStats.locationUnder(YouPage.location),
      ),
    );
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('Back'));
    await s.settleData();
    expect(s.location(), YouPage.location);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('S-62 at ${size.width.toInt()} × ${size.height.toInt()}, '
          'text × $scale: no overflow, every target at least 48', (
        tester,
      ) async {
        setScreen(tester, size, scale);
        final s = await _openStats(tester);
        await _playTheWeek(s);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await tester.tap(_inStats(find.text('Month')));
        await s.settleData();
        await _scrollTo(
          tester,
          find.byKey(const ValueKey('stats-column-node-7')),
        );
        await _tapColumn(tester, 7);
        expect(
          tester.widget<StatsColumnChart>(find.byType(StatsColumnChart)).picked,
          7,
        );
        expect(tester.takeException(), isNull);
        await _scrollTo(tester, find.text('Night'));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
