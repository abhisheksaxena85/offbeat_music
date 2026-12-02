// WI-040 session 2: the You tab (S-15 `B-S15-You`) on the app's fakes: the
// copy (no Sign in, ADR-008), this week's listening with a bar per day in
// the data tone, every link (week card, Listening stats, History,
// Appearance, Settings), the theme on Appearance, new plays shown live, and
// layouts at two phone sizes and two text sizes.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/stored_date_time.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/history/presentation/shared/you_controller.dart';
import 'package:offbeat_music/features/history/presentation/shared/you_page.dart';
import 'package:offbeat_music/features/history/presentation/studio/you_view.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_sections_controller.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../library/data/seeded_library.dart';
import '../../library/presentation/library_app.dart';

Finder _inYou(Finder finder) =>
    find.descendant(of: find.byType(YouView), matching: finder);

Finder _row(String label) => find.widgetWithText(OffbeatNavRow, label);

String _under(ShellScreen screen) => screen.locationUnder(YouPage.location);

/// Wednesday 9 September 2026, 10:00 local: the week began Monday the 7th.
final DateTime _wednesday = DateTime(2026, 9, 9, 10);

/// Starts the app in Studio at [_wednesday] and opens the You tab.
Future<LibraryApp> _openYou(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.app.homeStart = _wednesday;
  s.container.invalidate(homeDayProvider);
  s.router.go(YouPage.location);
  await s.settleData();
  expect(find.byType(YouPage), findsOneWidget);
  return s;
}

/// Records a play of [minutes] at [at] (local).
Future<void> _play(LibraryApp s, DateTime at, int minutes) async {
  await s.tester.runAsync(
    () => s.db
        .into(s.db.playEvents)
        .insert(
          PlayEventsCompanion.insert(
            trackId: seedTrackId(0, 0).value,
            playedAt: storedDateTime(at),
            listenedMs: minutes * 60000,
            sourceKind: const Value(null),
          ),
        ),
  );
  await s.settleData();
}

double _barHeight(WidgetTester tester, int day) =>
    tester.getSize(find.byKey(ValueKey('you-day-bar-$day'))).height;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: _inYou(find.byType(Scrollable)),
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

void main() {
  final l10n = AppLocalizationsEn();

  testWidgets("the artboard's copy: You, Listening on this phone, This "
      'week, More with four rows; no Sign in (ADR-008)', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _openYou(tester);

    expect(_inYou(find.text('You')), findsOneWidget);
    expect(tester.widget<Text>(_inYou(find.text('You'))).style?.fontSize, 26);
    expect(find.text('Listening on this phone'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
    expect(_inYou(find.text('More')), findsOneWidget);
    final rows = [
      for (final row in tester.widgetList<OffbeatNavRow>(
        find.byType(OffbeatNavRow),
      ))
        (row.label, row.icon, row.value),
    ];
    expect(rows, [
      ('Listening stats', OffbeatIcons.chartNoAxesColumn, null),
      ('History', OffbeatIcons.clock, null),
      ('Appearance', OffbeatIcons.palette, 'Dark'),
      ('Settings', OffbeatIcons.settings, null),
    ]);
    // The days under the bars, Monday first; no bars before any play.
    for (final letter in ['M', 'T', 'W', 'F', 'S']) {
      expect(find.text(letter), findsWidgets);
    }
    for (var day = 0; day < 7; day++) {
      expect(_barHeight(tester, day), 0);
    }
  });

  testWidgets("this week's time and a bar per day against the longest; "
      'plays before Monday are left out', (tester) async {
    final s = await _openYou(tester);
    await _play(s, DateTime(2026, 9, 6, 22), 300); // Sunday before
    await _play(s, DateTime(2026, 9, 7, 9), 30); // Monday
    await _play(s, DateTime(2026, 9, 8, 20), 45); // Tuesday
    await _play(s, DateTime(2026, 9, 8, 21), 15);
    await _play(s, DateTime(2026, 9, 9, 8), 15); // Wednesday

    expect(find.text('1 hr 45 min'), findsOneWidget);
    expect(_barHeight(tester, 0), 28);
    expect(_barHeight(tester, 1), 56);
    expect(_barHeight(tester, 2), 14);
    for (var day = 3; day < 7; day++) {
      expect(_barHeight(tester, day), 0);
    }
    expect(
      tester.getSemantics(find.byType(YouWeekCard)),
      isSemantics(
        label:
            'This week. 1 hr 45 min. Listening per day this week. Tuesday '
            'was the longest at 1 hr.',
        isLink: true,
      ),
    );
  });

  testWidgets('the bars are in the data tone of the playing track', (
    tester,
  ) async {
    await _openYou(tester);
    final card = find.byType(YouWeekCard);
    final tone = Theme.of(tester.element(card))
        .extension<AccentPalette>()!
        .dataTone;
    final bars = tester.widget<YouDayBars>(find.byType(YouDayBars));
    expect(bars.color, tone);
  });

  testWidgets('the week card opens Listening stats below the tab', (
    tester,
  ) async {
    final s = await _openYou(tester);
    await _tap(tester, find.byType(YouWeekCard));
    await s.settleData();
    expect(s.location(), _under(ShellScreens.listeningStats));
  });

  for (final (label, screen) in [
    ('Listening stats', ShellScreens.listeningStats),
    ('History', ShellScreens.history),
    ('Appearance', ShellScreens.appearance),
    ('Settings', ShellScreens.settings),
  ]) {
    testWidgets('$label opens ${screen.label}', (tester) async {
      final s = await _openYou(tester);
      await _tap(tester, _row(label));
      await s.settleData();
      expect(s.location(), _under(screen));
    });
  }

  testWidgets('Appearance shows the theme the app uses', (tester) async {
    final s = await _openYou(tester);
    await s.container
        .read(themeModeSettingProvider.notifier)
        .set(ThemeMode.light);
    await s.settleData();
    expect(tester.widget<OffbeatNavRow>(_row('Appearance')).value, 'Light');
  });

  testWidgets('a new play shows at once', (tester) async {
    final s = await _openYou(tester);
    await _play(s, DateTime(2026, 9, 9, 9), 12);
    expect(find.text('12 min'), findsOneWidget);
    expect(_barHeight(tester, 2), 56);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at $size, text ×$scale', (tester) async {
        setScreen(tester, size, scale);
        await _openYou(tester);
        expect(tester.takeException(), isNull);
        final last = _row('Settings');
        await tester.scrollUntilVisible(
          last,
          100,
          scrollable: _inYou(find.byType(Scrollable)),
        );
        await tester.pumpAndSettle();
        expect(last.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('the week as values', () {
    final monday = DateTime(2026, 9, 7);
    YouWeek week(List<int> minutes) =>
        YouWeek(monday, [for (final m in minutes) Duration(minutes: m)]);

    test('the whole week, and the longest day (the first of equals)', () {
      final w = week([30, 60, 15, 60, 0, 0, 0]);
      expect(w.listened, const Duration(minutes: 165));
      expect(w.longestDay, 1);
      expect(week([0, 0, 0, 0, 0, 0, 0]).longestDay, isNull);
    });

    test('day letters and the chart label', () {
      expect(youDayLetters(week(List.filled(7, 0)), 'en'), [
        'M',
        'T',
        'W',
        'T',
        'F',
        'S',
        'S',
      ]);
      expect(
        youWeekChartLabel(week(List.filled(7, 0)), l10n, 'en'),
        'Listening per day this week. Nothing played yet.',
      );
      expect(
        youWeekChartLabel(week([0, 0, 0, 0, 0, 96, 19]), l10n, 'en'),
        'Listening per day this week. Saturday was the longest at '
        '1 hr 36 min.',
      );
    });

    test('bar heights: a share of 56, at least 1 for any listening', () {
      const longest = Duration(minutes: 96);
      expect(YouDayBars.heightOf(longest, longest), 56);
      expect(YouDayBars.heightOf(const Duration(minutes: 48), longest), 28);
      expect(YouDayBars.heightOf(const Duration(seconds: 1), longest), 1);
      expect(YouDayBars.heightOf(Duration.zero, longest), 0);
      expect(YouDayBars.heightOf(Duration.zero, Duration.zero), 0);
    });
  });
}
