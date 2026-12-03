// WI-039 session 2: Studio's Settings (S-60 `B-S60-Settings`) on the app's
// fakes: the copy and groups (no Account, ADR-008; Storage in place of
// "Downloads and storage"), every row acting (Appearance, Playback,
// Equalizer, Sleep timer, Music folders, Storage, Scan, Car mode, About
// Offbeat), the Mode switch back to Simple, and layouts at two phone sizes
// and two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/player/presentation/shared/sleep_timer_sheet.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/app_version.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_page.dart';
import 'package:offbeat_music/features/settings/presentation/shared/storage_sheet.dart';
import 'package:offbeat_music/features/settings/presentation/studio/studio_settings_view.dart';

import 'settings_app.dart';

Finder _row(String label) => find.widgetWithText(OffbeatNavRow, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

String _under(ShellScreen screen) =>
    screen.locationUnder(AppRoutes.home(AppMode.studio));

void main() {
  testWidgets("the artboard's rows and icons: Appearance, Playback, "
      'Equalizer, Sleep timer; Library: Music folders, Storage, Scan; More: '
      'Car mode, About Offbeat; no Account, no Downloads', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await openSettings(tester, AppMode.studio);

    expect(find.byType(StudioSettingsView), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.bySemanticsLabel('Switch to Simple mode'), findsOneWidget);
    final rows = [
      for (final row in tester.widgetList<OffbeatNavRow>(
        find.byType(OffbeatNavRow),
      ))
        (row.label, row.icon, row.value),
    ];
    expect(rows, [
      ('Appearance', OffbeatIcons.palette, 'Dark'),
      ('Playback', OffbeatIcons.gauge, null),
      ('Equalizer', OffbeatIcons.slidersVertical, 'Off'),
      ('Sleep timer', OffbeatIcons.moon, 'Off'),
      ('Music folders', OffbeatIcons.folder, 'All folders'),
      ('Storage', OffbeatIcons.smartphone, '0 KB'),
      ('Scan for new music', OffbeatIcons.refreshCw, 'Never'),
      ('Car mode', OffbeatIcons.car, null),
      ('About Offbeat', OffbeatIcons.info, offbeatVersion),
    ]);
    expect(find.text('Crossfade, gapless, speed'), findsOneWidget);
    final view = find.byType(StudioSettingsView);
    for (final caption in ['Library', 'More']) {
      expect(
        find.descendant(of: view, matching: find.text(caption)),
        findsOneWidget,
      );
    }
    expect(find.text('Account'), findsNothing);
    expect(find.text('Downloads and storage'), findsNothing);
    // Studio's heading is display-m, Simple's display-l.
    expect(tester.widget<Text>(find.text('Settings')).style?.fontSize, 26);
    // The Mode switch is where Simple has it: the top bar's right end.
    expect(
      (tester.getCenter(find.bySemanticsLabel('Switch to Simple mode')).dy -
              tester.getCenter(find.bySemanticsLabel('Back')).dy)
          .abs(),
      lessThan(1),
    );
  });

  for (final (label, screen) in [
    ('Appearance', ShellScreens.appearance),
    ('Playback', ShellScreens.playbackSettings),
    ('Equalizer', ShellScreens.equalizer),
    ('Music folders', ShellScreens.folders),
    ('Car mode', ShellScreens.carMode),
  ]) {
    testWidgets('$label opens ${screen.label} below the same tab', (
      tester,
    ) async {
      final s = await openSettings(tester, AppMode.studio);
      await _tap(tester, _row(label));
      await s.settleData();
      expect(s.location(), _under(screen));
    });
  }

  testWidgets('Appearance shows the theme the app uses', (tester) async {
    final s = await openSettings(tester, AppMode.studio);
    await s.container
        .read(themeModeSettingProvider.notifier)
        .set(ThemeMode.light);
    await s.settleData();
    expect(tester.widget<OffbeatNavRow>(_row('Appearance')).value, 'Light');
  });

  testWidgets('Sleep timer opens the S-36 sheet over Settings', (tester) async {
    final s = await openSettings(tester, AppMode.studio);
    await _tap(tester, _row('Sleep timer'));
    await s.settleData();
    expect(s.location(), _under(ShellScreens.sleepTimer));
    expect(find.byType(SleepTimerSheet), findsOneWidget);
  });

  testWidgets('Storage opens its sheet: the music on the phone, the '
      'caches, Clear cache', (tester) async {
    final s = await openSettings(tester, AppMode.studio);
    await _tap(tester, _row('Storage'));
    await s.settleData();
    expect(find.byType(StorageSheet), findsOneWidget);
    expect(find.text('Music on this phone'), findsOneWidget);
    expect(find.text('Artwork, waveforms and visualizer'), findsOneWidget);
    expect(
      find.text(
        'Artwork comes back as your music is scanned again, waveforms when '
        'a song is opened, and the visualizer when you open it.',
      ),
      findsOneWidget,
    );
    expect(find.text('Clear cache'), findsOneWidget);
    s.router.pop();
    await s.settleData();
    expect(find.byType(StorageSheet), findsNothing);
    // A test has no app support folder, so the (keep-alive) waveform cache
    // fails and Riverpod retries it; let its retries run out in fake time.
    // `storage_sheet_test.dart` checks the sizes on test folders.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 10));
    }
  });

  testWidgets('About Offbeat opens the licence page', (tester) async {
    final s = await openSettings(tester, AppMode.studio);
    await _tap(tester, _row('About Offbeat'));
    await s.settleData();
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('the Mode switch opens Settings in Simple and stores it', (
    tester,
  ) async {
    final s = await openSettings(tester, AppMode.studio);
    await tester.tap(find.bySemanticsLabel('Switch to Simple mode'));
    await s.settleData();
    expect(s.location(), settingsLocation(AppMode.simple));
    expect(
      find.byWidgetPredicate(
        (w) => w is SettingsPage && w.mode == AppMode.simple,
      ),
      findsOneWidget,
    );
    expect(
      s.container.read(settingsRepositoryProvider).appMode,
      AppMode.simple,
    );
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at $size, text ×$scale', (tester) async {
        setScreen(tester, size, scale);
        await openSettings(tester, AppMode.studio);
        expect(tester.takeException(), isNull);
        final last = _row('About Offbeat');
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(last.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
