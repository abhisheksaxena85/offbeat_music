// WI-038 session 2: Sleep timer (S-36, `A-S36-SleepTimer` /
// `B-S36-SleepTimer`) in the app on fakes, opened over Now Playing: the
// parts in each mode (Studio adds Custom and Fade out), every control
// (presets, "When this track ends", Custom −/+, Fade out, "Turn timer
// off", Close), the time left on Now Playing (Simple's note, Studio's
// Timer tool), and the layout at two phone sizes × two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/sleep_timer.dart';
import 'package:offbeat_music/features/player/domain/sleep_timer_state.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';
import 'package:offbeat_music/features/player/presentation/shared/sleep_timer_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/sleep_timer_sheet.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../now_playing_app.dart';
import '../now_playing_support.dart';

/// Now Playing with the sleep timer sheet over it.
Future<NowPlayingApp> _open(
  WidgetTester tester,
  AppMode mode, {
  Size size = artboardPhone,
}) async {
  useScreen(tester, size);
  final app = await NowPlayingApp.launch(tester, mode);
  await app.open();
  if (mode == AppMode.studio) {
    // Studio's Timer tool opens it.
    await tester.ensureVisible(find.widgetWithText(StudioTool, 'Timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(StudioTool, 'Timer'));
  } else {
    app.router.go('${app.nowPlaying}/sleep-timer');
  }
  await app.settleAll();
  expect(find.byType(SleepTimerSheet), findsOneWidget);
  return app;
}

/// A countdown runs on a real timer: tests that start one turn it off
/// before they end.
Future<void> _end(NowPlayingApp app) async {
  await app.app.handler.sleepTimer.cancel();
  await app.settleAll();
}

/// [text] inside the sheet (Simple's note under it may say the same).
Finder _inSheet(String text) => find.descendant(
  of: find.byType(SleepTimerSheet),
  matching: find.text(text),
);

SleepTimer _timer(NowPlayingApp app) => app.app.handler.sleepTimer;

Finder _choice(String label) => find.widgetWithText(SleepTimerChoice, label);

bool _selected(WidgetTester tester, String label) =>
    tester.widget<SleepTimerChoice>(_choice(label)).selected;

void main() {
  testWidgets('Simple: title, six presets three a row, "When this track '
      'ends", the summary and "Turn timer off"; no Custom, no Fade out', (
    tester,
  ) async {
    final app = await _open(tester, AppMode.simple);
    expect(app.location(), '/s/home/now-playing/sleep-timer');
    expect(find.text('Stop playing in'), findsOneWidget);
    const presets = [
      '15 min',
      '30 min',
      '45 min',
      '1 hour',
      '90 min',
      '2 hours',
    ];
    for (final label in presets) {
      expect(_choice(label), findsOneWidget, reason: label);
    }
    expect(
      tester.getTopLeft(_choice('15 min')).dy,
      tester.getTopLeft(_choice('45 min')).dy,
    );
    expect(
      tester.getTopLeft(_choice('1 hour')).dy,
      greaterThan(tester.getTopLeft(_choice('15 min')).dy),
    );
    expect(tester.getSize(_choice('15 min')).height, greaterThanOrEqualTo(56));
    expect(_choice('When this track ends'), findsOneWidget);
    expect(find.text('No timer set'), findsOneWidget);
    expect(find.text('Turn timer off'), findsOneWidget);
    expect(find.text('Custom'), findsNothing);
    expect(find.text('Fade out'), findsNothing);
  });

  testWidgets('Simple: a preset starts a countdown without fade-out, filled '
      'while it runs; the summary says so; Now Playing shows the time left', (
    tester,
  ) async {
    final app = await _open(tester, AppMode.simple);
    await tester.tap(_choice('30 min'));
    await app.settleAll();
    final state = _timer(app).state as SleepTimerCountdown;
    expect(state.length, const Duration(minutes: 30));
    expect(state.fadeOut, isFalse, reason: 'fade-out is Studio only');
    expect(_selected(tester, '30 min'), isTrue);
    expect(_selected(tester, '15 min'), isFalse);
    expect(_inSheet('Music stops in 30 min'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await app.settleAll();
    expect(app.location(), '/s/home/now-playing');
    expect(find.byType(SleepTimerNote), findsOneWidget);
    expect(find.text('Music stops in 30 min'), findsOneWidget);

    // The note opens the sheet again.
    await tester.tap(find.byType(SleepTimerNote));
    await app.settleAll();
    expect(find.byType(SleepTimerSheet), findsOneWidget);
    await _end(app);
  });

  testWidgets('"When this track ends", then "Turn timer off"', (tester) async {
    final app = await _open(tester, AppMode.simple);
    await tester.tap(_choice('When this track ends'));
    await app.settleAll();
    expect(_timer(app).state, const SleepTimerEndOfTrack());
    expect(_selected(tester, 'When this track ends'), isTrue);
    expect(_inSheet('Music stops when this track ends'), findsOneWidget);

    await tester.tap(find.text('Turn timer off'));
    await app.settleAll();
    expect(_timer(app).state, const SleepTimerOff());
    expect(_selected(tester, 'When this track ends'), isFalse);
    expect(find.text('No timer set'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await app.settleAll();
    expect(find.byType(SleepTimerNote), findsNothing);
  });

  testWidgets('Studio: Custom and Fade out; a preset fades out while the '
      'setting is on; the Timer tool shows the time left', (tester) async {
    final app = await _open(tester, AppMode.studio);
    expect(app.location(), '/x/home/now-playing/sleep-timer');
    expect(find.text('Custom'), findsOneWidget);
    expect(find.text('25 min'), findsOneWidget, reason: 'stored default');
    expect(find.text('Fade out'), findsOneWidget);
    expect(
      find.text('Lowers the volume over the last 30 seconds'),
      findsOneWidget,
    );

    await tester.tap(_choice('45 min'));
    await app.settleAll();
    expect((_timer(app).state as SleepTimerCountdown).fadeOut, isTrue);

    await tester.tap(find.bySemanticsLabel('Close'));
    await app.settleAll();
    expect(find.widgetWithText(StudioTool, '45 min'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Sleep timer, Music stops in 45 min'),
      findsOneWidget,
    );
    await _end(app);
  });

  testWidgets('Studio: Custom − / + step five minutes, are stored and start '
      'that length; Fade out is stored and applied to the countdown', (
    tester,
  ) async {
    final app = await _open(tester, AppMode.studio);
    await tester.tap(find.bySemanticsLabel('Five minutes more'));
    await app.settleAll();
    expect(app.container.read(sleepTimerCustomMinutesSettingProvider), 30);
    expect(find.text('30 min'), findsWidgets);
    var state = _timer(app).state as SleepTimerCountdown;
    expect(state.length, const Duration(minutes: 30));

    await tester.tap(find.bySemanticsLabel('Five minutes less'));
    await tester.tap(find.bySemanticsLabel('Five minutes less'));
    await app.settleAll();
    expect(app.container.read(sleepTimerCustomMinutesSettingProvider), 20);
    state = _timer(app).state as SleepTimerCountdown;
    expect(state.length, const Duration(minutes: 20));
    expect(state.fadeOut, isTrue);

    await tester.tap(find.text('Fade out'));
    await app.settleAll();
    expect(app.container.read(sleepTimerFadeOutSettingProvider), isFalse);
    expect((_timer(app).state as SleepTimerCountdown).fadeOut, isFalse);

    await tester.tap(_choice('15 min'));
    await app.settleAll();
    expect((_timer(app).state as SleepTimerCountdown).fadeOut, isFalse);
    await _end(app);
  });

  test('time left reads in whole minutes, rounded up', () {
    final l10n = AppLocalizationsEn();
    expect(sleepTimerTimeLeft(const Duration(seconds: 1), l10n), '1 min');
    expect(sleepTimerTimeLeft(const Duration(minutes: 24), l10n), '24 min');
    expect(
      sleepTimerTimeLeft(const Duration(minutes: 23, seconds: 1), l10n),
      '24 min',
    );
    expect(sleepTimerTimeLeft(const Duration(hours: 1), l10n), '1 hour');
    expect(sleepTimerTimeLeft(const Duration(minutes: 65), l10n), '1 hr 5 min');
    expect(sleepTimerTimeLeft(const Duration(hours: 2), l10n), '2 hours');
    expect(sleepTimerLengthLabel(const Duration(minutes: 90), l10n), '90 min');
  });

  for (final mode in AppMode.values) {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets('${mode.name} lays out at $size, text ×$scale', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _open(tester, mode, size: size);
          expect(tester.takeException(), isNull);
          final last = find.text('Turn timer off');
          await tester.ensureVisible(last);
          await tester.pumpAndSettle();
          expect(last.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
