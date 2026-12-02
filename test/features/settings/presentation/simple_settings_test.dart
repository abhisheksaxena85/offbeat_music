// WI-039 session 1: Simple's Settings (S-60 `A-S60-Settings`) on the app's
// fakes: the copy, every row acting (theme live, three playback switches
// stored, Music folders' value, Scan for new music, Version, Open-source
// licences), the Mode switch (WI-027's service: stays on Settings,
// playback goes on), Back, and layouts at two phone sizes and two text
// sizes.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/design/components/controls/segmented.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/player/data/queue_providers.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/app_version.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/music_folders_sheet.dart';
import 'package:offbeat_music/features/settings/presentation/simple/simple_settings_view.dart';

import '../../library/data/seeded_library.dart';
import 'settings_app.dart';

Finder _switch(String label) => find.widgetWithText(OffbeatSwitchRow, label);
Finder _row(String label) => find.widgetWithText(OffbeatNavRow, label);

Future<int> _storedTracks(LibraryApp s) async => (await s.tester.runAsync(
  () async => (await s.db.select(s.db.tracks).get()).length,
))!;

/// Scrolls [finder] to the middle of the screen (clear of the dock), then
/// taps it.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

/// Lets the app move on while music plays (the dock's turning sleeve
/// never lets `pumpAndSettle` finish).
Future<void> _playingFrames(LibraryApp s) async {
  for (var i = 0; i < 10; i++) {
    await s.tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await s.tester.pump(const Duration(milliseconds: 100));
  }
}

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(SimpleSettingsView))).brightness;

void main() {
  testWidgets('the artboard\'s copy: Mode switch, Settings, Theme, '
      'Playback, Library, About, in that order', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await openSettings(tester, AppMode.simple);

    expect(find.byType(SimpleSettingsView), findsOneWidget);
    expect(find.text('Mode'), findsOneWidget);
    expect(find.byType(OffbeatModeSwitch), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    for (final text in [
      'Theme',
      'System',
      'Dark',
      'Light',
      'Playback',
      'Crossfade between songs',
      'Gapless playback',
      'Normalise volume',
      'Keeps every song at a similar loudness',
      'Library',
      'Music folders',
      'All folders',
      'Scan for new music',
      'Never',
      'About',
      'Version',
      offbeatVersion,
      'Open-source licences',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Theme'), lessThan(top('Playback')));
    expect(top('Playback'), lessThan(top('Library')));
    expect(top('Library'), lessThan(top('About')));
    // The Mode switch sits in the top bar, level with Back.
    expect(
      (tester.getCenter(find.text('Simple')).dy -
              tester.getCenter(find.bySemanticsLabel('Back')).dy)
          .abs(),
      lessThan(1),
    );
    // Rows 56 tall; the theme options 44 drawn in 48 px targets.
    expect(tester.getSize(_switch('Gapless playback')).height, 56);
    expect(tester.getSize(_row('Version')).height, 56);
  });

  testWidgets('theme: Light, System and Dark apply at once, without a '
      'restart, and are stored', (tester) async {
    final s = await openSettings(tester, AppMode.simple);
    expect(_brightness(tester), Brightness.dark);

    await tester.tap(find.text('Light'));
    await s.settleData();
    expect(_brightness(tester), Brightness.light);
    expect(s.container.read(themeModeSettingProvider), ThemeMode.light);
    expect(
      s.container.read(settingsRepositoryProvider).themeMode,
      ThemeMode.light,
    );
    final control = tester.widget<OffbeatSegmentedControl<ThemeMode>>(
      find.byType(OffbeatSegmentedControl<ThemeMode>),
    );
    expect(control.selected, ThemeMode.light);

    await tester.tap(find.text('System'));
    await s.settleData();
    expect(s.container.read(themeModeSettingProvider), ThemeMode.system);
    // The test platform is light.
    expect(_brightness(tester), Brightness.light);

    await tester.tap(find.text('Dark'));
    await s.settleData();
    expect(_brightness(tester), Brightness.dark);
  });

  testWidgets('the three playback switches show and store their settings '
      '(defaults: crossfade off (ADR-006, WI-043), gapless on, normalise '
      'off)', (tester) async {
    final s = await openSettings(tester, AppMode.simple);
    final store = s.container.read(settingsRepositoryProvider);
    bool on(String label) =>
        tester.widget<OffbeatSwitchRow>(_switch(label)).value;

    expect(on('Crossfade between songs'), isFalse);
    expect(on('Gapless playback'), isTrue);
    expect(on('Normalise volume'), isFalse);

    await _tap(tester, _switch('Crossfade between songs'));
    await _tap(tester, _switch('Gapless playback'));
    await _tap(tester, _switch('Normalise volume'));
    await s.settleData();
    expect(on('Crossfade between songs'), isTrue);
    expect(on('Gapless playback'), isFalse);
    expect(on('Normalise volume'), isTrue);
    expect(
      (store.crossfadeEnabled, store.gapless, store.normaliseVolume),
      (true, false, true),
    );

    await _tap(tester, _switch('Normalise volume'));
    await s.settleData();
    expect(store.normaliseVolume, isFalse);
  });

  testWidgets('Music folders shows the folders the library reads, and '
      'opens the Music folders sheet (WI-045)', (tester) async {
    final s = await openSettings(tester, AppMode.simple);
    final row = tester.widget<OffbeatNavRow>(_row('Music folders'));
    expect(row.onTap, isNotNull);
    expect(row.showChevron, isTrue);
    expect(row.value, 'All folders');

    await s.container.read(includedFoldersSettingProvider.notifier).set({
      'external_primary/Music/A',
      'external_primary/Music/B',
    });
    await s.settleData();
    expect(find.text('2 folders'), findsOneWidget);
    await s.container.read(includedFoldersSettingProvider.notifier).set({
      'external_primary/Music/A',
    });
    await s.settleData();
    expect(find.text('1 folder'), findsOneWidget);
    await s.container.read(includedFoldersSettingProvider.notifier).set({});
    await s.container.read(excludedFoldersSettingProvider.notifier).set({
      'external_primary/Music/A',
    });
    await s.settleData();
    expect(find.text('1 left out'), findsOneWidget);
  });

  testWidgets('the Music folders sheet lists each storage\'s music folders '
      'with a switch; off leaves the folder out and scans the library '
      'without it, on brings it back (AC1)', (tester) async {
    final s = await openSettings(tester, AppMode.simple, onPhone: true);
    await _tap(tester, _row('Music folders'));
    await s.settleData();

    expect(find.byType(MusicFoldersSheet), findsOneWidget);
    expect(
      find.text('Turn a folder off to leave its songs out of your library.'),
      findsOneWidget,
    );
    final phone = find.widgetWithText(OffbeatSwitchRow, 'Phone, 225 songs');
    final card = find.widgetWithText(OffbeatSwitchRow, 'SD card, 15 songs');
    expect(phone, findsOneWidget);
    expect(card, findsOneWidget);
    expect(tester.widget<OffbeatSwitchRow>(card).label, 'Music');
    expect(tester.widget<OffbeatSwitchRow>(card).value, isTrue);
    // No crumbs or file lists in Simple.
    expect(find.text('Play folder'), findsNothing);

    await tester.tap(card);
    await s.settleData();
    await s.settleData();

    expect(s.container.read(excludedFoldersSettingProvider), {
      '$seedCard/Music',
    });
    final cardRow = find.widgetWithText(OffbeatSwitchRow, 'SD card, left out');
    expect(tester.widget<OffbeatSwitchRow>(cardRow).value, isFalse);
    expect(await _storedTracks(s), 225);

    await tester.tap(cardRow);
    await s.settleData();
    await s.settleData();
    expect(s.container.read(excludedFoldersSettingProvider), isEmpty);
    expect(await _storedTracks(s), 240);
    expect(card, findsOneWidget);

    Navigator.of(tester.element(find.byType(MusicFoldersSheet))).pop();
    await s.settleData();
    expect(
      tester.widget<OffbeatNavRow>(_row('Music folders')).value,
      'All folders',
    );
  });

  testWidgets('Scan for new music scans; without access it says so; with '
      'access it shows "Scanning…", then when it finished, also after a '
      'relaunch (stored)', (tester) async {
    final s = await openSettings(tester, AppMode.simple);
    expect(find.text('Never'), findsOneWidget);

    await _tap(tester, _row('Scan for new music'));
    await s.settleData();
    expect(find.text('No access to music'), findsOneWidget);
    expect(s.container.read(lastScanAtSettingProvider), isNull);

    s.app.source.access = MusicAccess.granted;
    await _tap(tester, _row('Scan for new music'));
    await tester.pump();
    expect(find.text('Scanning…'), findsOneWidget);
    // The scan removes the seeded songs (the fake phone has none): real
    // database time.
    for (
      var i = 0;
      i < 20 && find.text('Scanning…').evaluate().isNotEmpty;
      i++
    ) {
      await s.settleData();
    }
    expect(find.text('Scanning…'), findsNothing);
    final at = s.container.read(lastScanAtSettingProvider);
    expect(at, isNotNull);
    expect(at!.isUtc, isTrue);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is OffbeatNavRow &&
            w.label == 'Scan for new music' &&
            (w.value?.startsWith('Today, ') ?? false),
      ),
      findsOneWidget,
    );
    // Stored for the next launch.
    expect(s.container.read(settingsRepositoryProvider).lastScanAt, at);
  });

  testWidgets('Version is information; Open-source licences opens the '
      'licence page over the shell, with the app\'s name and version', (
    tester,
  ) async {
    final s = await openSettings(tester, AppMode.simple);
    expect(tester.widget<OffbeatNavRow>(_row('Version')).onTap, isNull);

    await _tap(tester, _row('Open-source licences'));
    await s.settleData();
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('Offbeat'), findsWidgets);
    expect(find.text(offbeatVersion), findsWidgets);

    await tester.pageBack();
    await s.settleData();
    expect(find.byType(LicensePage), findsNothing);
    expect(find.byType(SimpleSettingsView), findsOneWidget);
  });

  testWidgets('the Mode switch opens Settings in Studio (WI-027\'s '
      'service), stores the mode, and the music plays on', (tester) async {
    final s = await openSettings(tester, AppMode.simple);
    unawaited(
      s.container.read(queueControlsProvider).playNext([
        seedTrack(0, 0),
        seedTrack(0, 1),
      ]),
    );
    await s.settleData();
    await s.settlePlayback();
    unawaited(s.app.handler.play());
    await s.settlePlayback();
    final handler = s.app.handler;
    expect(handler.playbackState.value.playing, isTrue);
    final queue = [for (final item in handler.queue.value) item.id];
    final calls = s.app.engine.calls.length;

    await tester.tap(find.bySemanticsLabel('Switch to Studio mode'));
    // Frames, not pumpAndSettle: the playing dock never settles.
    await _playingFrames(s);
    expect(s.location(), settingsLocation(AppMode.studio));
    expect(
      s.container.read(settingsRepositoryProvider).appMode,
      AppMode.studio,
    );
    expect(handler.playbackState.value.playing, isTrue);
    expect([for (final item in handler.queue.value) item.id], queue);
    // Nothing reached the engine: no reload, no pause, no stop.
    expect(s.app.engine.calls.skip(calls), isEmpty);
    await s.stopPlayback();
  });

  testWidgets('the mode that is on does nothing; Back returns to Home', (
    tester,
  ) async {
    final s = await openSettings(tester, AppMode.simple);
    await tester.tap(find.text('Simple'));
    await s.settleData();
    expect(s.location(), settingsLocation(AppMode.simple));

    await tester.tap(find.bySemanticsLabel('Back'));
    await s.settleData();
    expect(s.location(), AppRoutes.home(AppMode.simple));
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at $size, text ×$scale', (tester) async {
        setScreen(tester, size, scale);
        await openSettings(tester, AppMode.simple);
        expect(tester.takeException(), isNull);
        final last = _row('Open-source licences');
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(last.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
