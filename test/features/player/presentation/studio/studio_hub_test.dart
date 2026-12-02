// WI-040 session 1: the Studio tab (S-14 `B-S14-Studio`) on the app's
// fakes: the copy, the equalizer preview and the five tool tiles (no
// Visualizer, ADR-008), each opening its screen below the tab, the live
// values (crossfade, speed, sleep timer), and layouts at two phone sizes
// and two text sizes. The iOS variant (no equalizer preview) is N/A
// (ADR-009: Android only).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/player/data/sleep_timer_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/player/domain/sleep_timer_state.dart';
import 'package:offbeat_music/features/player/presentation/shared/sleep_timer_sheet.dart';
import 'package:offbeat_music/features/player/presentation/shared/studio_hub_page.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_hub_view.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../../library/presentation/library_app.dart';
import '../now_playing_app.dart';

Finder _inHub(Finder finder) =>
    find.descendant(of: find.byType(StudioHubView), matching: finder);

Finder _tile(String title) => find.widgetWithText(StudioHubTile, title);

String _under(ShellScreen screen) =>
    screen.locationUnder(StudioHubPage.location);

/// Starts the app in Studio and opens the Studio tab.
Future<LibraryApp> _openHub(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.router.go(StudioHubPage.location);
  await s.settleData();
  expect(find.byType(StudioHubPage), findsOneWidget);
  return s;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: _inHub(find.byType(Scrollable)),
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

void main() {
  final l10n = AppLocalizationsEn();

  testWidgets("the artboard's copy: the heading, the equalizer card and "
      'five tools; no Visualizer (ADR-008)', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _openHub(tester);

    expect(_inHub(find.text('Studio')), findsOneWidget);
    expect(
      tester.widget<Text>(_inHub(find.text('Studio'))).style?.fontSize,
      26,
    );
    final card = find.byType(StudioHubEqCard);
    expect(
      find.descendant(of: card, matching: find.text('Equalizer')),
      findsOneWidget,
    );
    expect(find.descendant(of: card, matching: find.text('Off')), findsOne);
    final tiles = [
      for (final tile in tester.widgetList<StudioHubTile>(
        find.byType(StudioHubTile),
      ))
        (tile.title, tile.icon, tile.subtitle),
    ];
    expect(tiles, [
      // The artboard draws "6 seconds"; off by default (ADR-006, WI-043).
      ('Crossfade', OffbeatIcons.blend, 'Off'),
      ('Sleep timer', OffbeatIcons.moon, 'Off'),
      ('Output', OffbeatIcons.speaker, 'Phone speaker'),
      ('Speed', OffbeatIcons.gauge, 'Normal'),
      ('Car mode', OffbeatIcons.car, 'Big buttons for the road'),
    ]);
    expect(find.text('Visualizer'), findsNothing);
    expect(find.text('Full-screen ambience'), findsNothing);
  });

  testWidgets('two tiles a row, the same height, 8 apart, 20 from the '
      'edges; the card above them', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _openHub(tester);
    final crossfade = tester.getRect(_tile('Crossfade'));
    final sleep = tester.getRect(_tile('Sleep timer'));
    final output = tester.getRect(_tile('Output'));
    final card = tester.getRect(find.byType(StudioHubEqCard));
    expect(crossfade.left, 20);
    expect(sleep.right, 370);
    expect(sleep.left - crossfade.right, 8);
    expect(crossfade.width, sleep.width);
    // At least 92 (the test font draws each letter 1 em wide, so a title
    // may take two lines here).
    expect(crossfade.height, greaterThanOrEqualTo(92));
    expect(sleep.height, crossfade.height);
    expect(output.top - crossfade.bottom, 8);
    expect(crossfade.top - card.bottom, 8);
    expect(card.left, 20);
    expect(card.right, 370);
    // 16 + title 24 + 1 + label 16 + 12 + bands 56 + 16.
    expect(card.height, 141);
    // Car mode, alone on the last row, keeps a column's width.
    expect(tester.getRect(_tile('Car mode')).width, crossfade.width);
  });

  testWidgets('each card is one link that says its value', (tester) async {
    await _openHub(tester);
    expect(
      tester.getSemantics(_tile('Crossfade')),
      isSemantics(label: 'Crossfade. Off', isLink: true),
    );
    expect(
      tester.getSemantics(_tile('Output')),
      isSemantics(label: 'Output. Phone speaker', isLink: true),
    );
    expect(
      tester.getSemantics(find.byType(StudioHubEqCard)),
      isSemantics(label: 'Equalizer. Off', isLink: true),
    );
  });

  testWidgets('the Equalizer card opens the Equalizer below the tab', (
    tester,
  ) async {
    final s = await _openHub(tester);
    await _tap(tester, find.byType(StudioHubEqCard));
    await s.settleData();
    expect(s.location(), _under(ShellScreens.equalizer));
  });

  for (final (title, screen) in [
    ('Crossfade', ShellScreens.playbackSettings),
    ('Output', ShellScreens.outputDevice),
    ('Speed', ShellScreens.playbackSettings),
    ('Car mode', ShellScreens.carMode),
  ]) {
    testWidgets('$title opens ${screen.label}', (tester) async {
      final s = await _openHub(tester);
      await _tap(tester, _tile(title));
      await s.settleData();
      expect(s.location(), _under(screen));
    });
  }

  testWidgets('Sleep timer opens the S-36 sheet over the tab', (tester) async {
    final s = await _openHub(tester);
    await _tap(tester, _tile('Sleep timer'));
    await s.settleData();
    expect(s.location(), _under(ShellScreens.sleepTimer));
    expect(find.byType(SleepTimerSheet), findsOneWidget);
  });

  testWidgets('the tiles follow the settings and the timer live', (
    tester,
  ) async {
    final s = await _openHub(tester);
    String? valueOf(String title) =>
        tester.widget<StudioHubTile>(_tile(title)).subtitle;

    await s.container.read(crossfadeEnabledSettingProvider.notifier).set(true);
    await s.container.read(crossfadeSecondsSettingProvider.notifier).set(9);
    await s.container.read(playbackSpeedSettingProvider.notifier).set(1.25);
    s.container.read(sleepTimerProvider).stopAtEndOfTrack();
    await s.settleData();
    expect(valueOf('Crossfade'), '9 seconds');
    expect(valueOf('Speed'), '1.25×');
    expect(valueOf('Sleep timer'), 'Track end');

    await s.container.read(crossfadeEnabledSettingProvider.notifier).set(false);
    await s.container.read(sleepTimerProvider).cancel();
    await s.settleData();
    expect(valueOf('Crossfade'), 'Off');
    expect(valueOf('Sleep timer'), 'Off');
  });

  testWidgets('Output names the output music goes to, as Now Playing '
      'does', (tester) async {
    final app = await NowPlayingApp.launch(tester, AppMode.studio);
    app.router.go(StudioHubPage.location);
    await app.settleAll();
    String? output() => tester.widget<StudioHubTile>(_tile('Output')).subtitle;
    expect(output(), 'Phone speaker');

    app.outputs.set(const [
      AudioOutput.speaker,
      AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds'),
    ]);
    await app.settleAll();
    expect(output(), 'Studio Buds');
    expect(
      tester.getSemantics(_tile('Output')),
      isSemantics(label: 'Output. Studio Buds', isLink: true),
    );
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at $size, text ×$scale', (tester) async {
        setScreen(tester, size, scale);
        await _openHub(tester);
        expect(tester.takeException(), isNull);
        // Tiles of a row grow together with the text.
        await tester.scrollUntilVisible(
          _tile('Sleep timer'),
          100,
          scrollable: _inHub(find.byType(Scrollable)),
        );
        expect(
          tester.getSize(_tile('Crossfade')).height,
          tester.getSize(_tile('Sleep timer')).height,
        );
        final last = _tile('Car mode');
        await tester.scrollUntilVisible(
          last,
          100,
          scrollable: _inHub(find.byType(Scrollable)),
        );
        await tester.pumpAndSettle();
        expect(last.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('values as text', () {
    test('equalizer: "Warm, for Studio Buds" while on, else Off (WI-041)', () {
      EqSettings preset(String id, {bool on = true}) => EqSettings.preset(
        EqPreset.builtIns.firstWhere((p) => p.id == id),
        enabled: on,
      );
      expect(
        studioHubEqualizerText(EqSettings.initial, 'Phone speaker', l10n),
        'Off',
      );
      expect(
        studioHubEqualizerText(preset('warm'), 'Studio Buds', l10n),
        'Warm, for Studio Buds',
      );
      expect(
        studioHubEqualizerText(preset('bass-boost', on: false), 'X', l10n),
        'Off',
      );
      expect(
        studioHubEqualizerText(
          EqSettings(enabled: true, presetId: null, gainsDb: List.filled(7, 1)),
          'Headphones',
          l10n,
        ),
        'Custom, for Headphones',
      );
    });

    test('crossfade: seconds while on, Off while off', () {
      String text(bool on, int seconds) =>
          studioHubCrossfadeText(enabled: on, seconds: seconds, l10n: l10n);
      expect(text(true, 6), '6 seconds');
      expect(text(true, 1), '1 second');
      expect(text(false, 6), 'Off');
    });

    test('speed: Normal at 1×, else without trailing zeros', () {
      expect(studioHubSpeedText(1, l10n), 'Normal');
      expect(studioHubSpeedText(0.5, l10n), '0.5×');
      expect(studioHubSpeedText(0.75, l10n), '0.75×');
      expect(studioHubSpeedText(1.25, l10n), '1.25×');
      expect(studioHubSpeedText(1.5, l10n), '1.5×');
      expect(studioHubSpeedText(2, l10n), '2×');
    });

    test('sleep timer: Off, the time left, Track end', () {
      expect(studioHubSleepTimerText(const SleepTimerOff(), null, l10n), 'Off');
      expect(
        studioHubSleepTimerText(const SleepTimerEndOfTrack(), null, l10n),
        'Track end',
      );
    });
  });
}
