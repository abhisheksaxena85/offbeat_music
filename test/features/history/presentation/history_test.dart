// WI-045 session 3: History (S-26 `B-S26-History`) in the app on the
// seeded library's plays: opened from Studio Home and the You tab, plays
// grouped by day with their times, a row playing History from it, "Clear"
// asking first (Cancel keeps everything; "Clear history" removes every
// play, the screen shows its empty block), and the layout at two phone
// sizes and two text sizes. Also the day headings and times as words.
// BUG-022: a song with no artist tag (stored blank) reads "Unknown artist".
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/history/presentation/shared/history_controller.dart';
import 'package:offbeat_music/features/history/presentation/shared/history_page.dart';
import 'package:offbeat_music/features/history/presentation/shared/you_page.dart';
import 'package:offbeat_music/features/history/presentation/studio/history_view.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_sections_controller.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../library/data/seeded_library.dart';
import '../../library/presentation/library_app.dart';

final String _home = AppRoutes.home(AppMode.studio);

/// Starts the app in Studio a day after the seeded plays and opens History
/// below Home.
Future<LibraryApp> _openHistory(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.app.homeStart = seedPlaysStart.toLocal().add(const Duration(days: 1));
  s.container.invalidate(homeDayProvider);
  s.router.go(ShellScreens.history.locationUnder(_home));
  await s.settleData();
  expect(find.byType(HistoryPage), findsOneWidget);
  return s;
}

Finder _scroll() => find.descendant(
  of: find.byType(HistoryView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

Finder _clear() => find.widgetWithText(OffbeatLinkButton, 'Clear');

Future<int> _storedPlays(LibraryApp s) async =>
    (await s.tester.runAsync(() => s.db.select(s.db.playEvents).get()))!.length;

PlayedTrack _played(int id, DateTime at) => PlayedTrack(
  playId: id,
  playedAt: at,
  track: Track(
    id: MediaId.mediaStore(id),
    uri: 'content://media/external/audio/media/$id',
    title: 'Song $id',
    artist: 'Mira Solanke',
    artistId: MediaId.mediaStore(1),
    album: 'Low Tide Radio',
    albumId: MediaId.mediaStore(2),
    duration: const Duration(minutes: 3),
    dateAdded: DateTime.utc(2026),
    dateModified: DateTime.utc(2026),
  ),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('words', () {
    setUpAll(() => initializeDateFormatting('en'));

    final today = DateTime(2026, 12, 2); // a Wednesday

    test('day headings: Today, Yesterday, the weekday, the date', () {
      expect(historyDayLabel(today, today, l10n), 'Today');
      expect(historyDayLabel(DateTime(2026, 12, 1), today, l10n), 'Yesterday');
      expect(historyDayLabel(DateTime(2026, 11, 28), today, l10n), 'Saturday');
      expect(
        historyDayLabel(DateTime(2026, 11, 25), today, l10n),
        '25 November',
      );
      expect(
        historyDayLabel(DateTime(2025, 12, 31), today, l10n),
        '31 December 2025',
      );
    });

    test('times as the artboard writes them', () {
      expect(historyTimeLabel(DateTime(2026, 12, 2, 21, 42), l10n), '9:42 pm');
      expect(historyTimeLabel(DateTime(2026, 12, 2, 8, 2), l10n), '8:02 am');
    });

    test('plays in days by local date, newest first', () {
      final plays = [
        _played(4, DateTime(2026, 12, 2, 21, 42)),
        _played(3, DateTime(2026, 12, 2, 8, 15)),
        _played(2, DateTime(2026, 12, 1, 23, 5)),
        _played(1, DateTime(2026, 11, 20, 7, 0)),
      ];
      final days = historyDays(plays);
      expect(
        [for (final d in days) d.day],
        [DateTime(2026, 12, 2), DateTime(2026, 12, 1), DateTime(2026, 11, 20)],
      );
      expect([for (final p in days.first.plays) p.playId], [4, 3]);
      expect(historyDays(const []), isEmpty);
    });
  });

  testWidgets('Studio Home\'s and the You tab\'s History links open it', (
    tester,
  ) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(_home);
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('History').first);
    await s.settleData();
    expect(s.location(), ShellScreens.history.locationUnder(_home));
    expect(find.byType(HistoryView), findsOneWidget);

    s.router.go(YouPage.location);
    await s.settleData();
    await tester.tap(find.text('History'));
    await s.settleData();
    expect(s.location(), ShellScreens.history.locationUnder(YouPage.location));
    expect(find.byType(HistoryView), findsOneWidget);
  });

  testWidgets('the seeded plays by day, newest first, each with its time', (
    tester,
  ) async {
    await _openHistory(tester);

    expect(find.text('History'), findsOneWidget);
    expect(_clear(), findsOneWidget);
    // The newest play: 3/2, 500 minutes after the plays began.
    final newest = seedPlaysStart.add(const Duration(minutes: 500));
    final first = tester.widget<OffbeatListRow>(
      find.byType(OffbeatListRow).first,
    );
    expect(first.title, seedTrack(3, 2).title);
    expect(find.text(historyTimeLabel(newest, l10n)), findsWidgets);
    expect(tester.getSize(find.byType(OffbeatListRow).first).height, 52);
    // Every day of the plays has its heading ("Yesterday" for the newest).
    expect(find.text('Yesterday'), findsOneWidget);
  });

  testWidgets('BUG-022: a song with no artist tag reads "Unknown artist"', (
    tester,
  ) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.app.homeStart = seedPlaysStart.toLocal().add(const Duration(days: 1));
    s.container.invalidate(homeDayProvider);
    // The newest play's song (3/2) loses its artist tag: stored blank.
    await tester.runAsync(
      () =>
          (s.db.update(s.db.tracks)
                ..where((t) => t.id.equals(seedTrackId(3, 2).value)))
              .write(const TracksCompanion(artist: Value(''))),
    );
    s.router.go(ShellScreens.history.locationUnder(_home));
    await s.settleData();

    final first = tester.widget<OffbeatListRow>(
      find.byType(OffbeatListRow).first,
    );
    expect(first.title, seedTrack(3, 2).title);
    expect(first.subtitle, 'Unknown artist');
    for (final row in tester.widgetList<OffbeatListRow>(
      find.byType(OffbeatListRow),
    )) {
      expect(row.subtitle?.trim(), isNotEmpty, reason: row.title);
    }
  });

  testWidgets('a row plays History from that play', (tester) async {
    final s = await _openHistory(tester);

    await tester.tap(find.byType(OffbeatListRow).at(1));
    await s.settlePlayback();
    expect(s.app.handler.queue.value, hasLength(19));
    expect(s.app.handler.queueSource, PlaySource.other);
    expect(s.app.handler.playbackState.value.queueIndex, 1);
    await s.stopPlayback();
  });

  testWidgets('Clear asks first: Cancel keeps every play', (tester) async {
    final s = await _openHistory(tester);

    await tester.tap(_clear());
    await tester.pumpAndSettle();
    expect(find.byType(HistoryClearSheet), findsOneWidget);
    expect(find.text('Clear history?'), findsOneWidget);

    await tester.tap(find.widgetWithText(OffbeatPillButton, 'Cancel'));
    await s.settleData();
    expect(find.byType(HistoryClearSheet), findsNothing);
    expect(await _storedPlays(s), 19);
    expect(find.byType(OffbeatListRow), findsWidgets);
  });

  testWidgets('"Clear history" removes every play; the empty block shows '
      'and Clear is off', (tester) async {
    final s = await _openHistory(tester);

    await tester.tap(_clear());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OffbeatPillButton, 'Clear history'));
    await s.settleData();

    expect(await _storedPlays(s), 0);
    expect(find.byType(OffbeatListRow), findsNothing);
    expect(find.text('Nothing played yet'), findsOneWidget);
    expect(tester.widget<OffbeatLinkButton>(_clear()).onPressed, isNull);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale', (tester) async {
        setScreen(tester, size, scale);
        final s = await _openHistory(tester);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byType(OffbeatListRow).last,
          200,
          scrollable: _scroll(),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(_clear(), -400, scrollable: _scroll());
        await tester.tap(_clear());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.widgetWithText(OffbeatPillButton, 'Cancel'));
        await s.settleData();
      });
    }
  }
}
