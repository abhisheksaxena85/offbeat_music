// WI-042 session 2: Studio's Playback settings (S-51
// `B-S51-PlaybackSettings`) on the app's fakes: the copy (Crossfade waits
// for WI-043; Quality hidden, ADR-008; Mono audio shows the phone's own
// setting and opens Accessibility settings since WI-058), every control stored at
// once and reaching playback (speed, normalise, gapless on the fake engine
// through `playbackSettingsSyncProvider`), Back. Simple has no S-51: its
// switches on Settings reach playback too. Layouts at two phone sizes and
// two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/design/components/controls/segmented.dart';
import 'package:offbeat_music/design/components/controls/slider.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/playback_settings_page.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_page.dart';
import 'package:offbeat_music/features/settings/presentation/studio/studio_playback_settings_view.dart';

import 'settings_app.dart';

String get _playback =>
    ShellScreens.playbackSettings.locationUnder(AppRoutes.home(AppMode.studio));

Future<LibraryApp> _open(WidgetTester tester) async {
  final s = await openSettings(tester, AppMode.studio);
  await tester.tap(find.widgetWithText(OffbeatNavRow, 'Playback'));
  await s.settleData();
  expect(s.location(), _playback);
  expect(find.byType(PlaybackSettingsPage), findsOneWidget);
  return s;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

Finder _switch(String label) => find.widgetWithText(OffbeatSwitchRow, label);

bool _on(WidgetTester tester, String label) =>
    tester.widget<OffbeatSwitchRow>(_switch(label)).value;

OffbeatSliderRow _slider(WidgetTester tester) =>
    tester.widget<OffbeatSliderRow>(find.byType(OffbeatSliderRow));

/// A tap on the Crossfade slider [fraction] of the way along its track.
Future<void> _tapSlider(WidgetTester tester, double fraction) async {
  final row = find.byType(OffbeatSliderRow);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  final track = find.descendant(of: row, matching: find.byType(CustomPaint));
  final rect = tester.getRect(track.last);
  await tester.tapAt(Offset(rect.left + rect.width * fraction, rect.center.dy));
}

void main() {
  testWidgets("the artboard's copy, in order, with the defaults", (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844), 1);
    await _open(tester);
    for (final text in [
      'Playback',
      'Crossfade',
      '12 s',
      'Gapless playback',
      'Normalise volume',
      'Keeps every song at a similar loudness',
      'Speed',
      '0.75×',
      'Normal',
      '1.25×',
      '1.5×',
      'When something interrupts',
      'Resume after a call',
      'Pause when headphones disconnect',
      'Mono audio',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Playback'), lessThan(top('Crossfade')));
    expect(top('Crossfade'), lessThan(top('Gapless playback')));
    expect(top('Gapless playback'), lessThan(top('Normalise volume')));
    expect(top('Normalise volume'), lessThan(top('Mono audio')));
    expect(top('Mono audio'), lessThan(top('Speed')));
    expect(top('Speed'), lessThan(top('When something interrupts')));
    expect(
      top('Resume after a call'),
      lessThan(top('Pause when headphones disconnect')),
    );
    // Crossfade off by default (ADR-006): the value and the left end both
    // read "Off".
    expect(find.text('Off'), findsNWidgets(2));
    expect(_slider(tester).value, 0);
    // Not built here: Quality (ADR-008).
    for (final text in ['Quality', 'Streaming', 'Downloads']) {
      expect(find.text(text), findsNothing, reason: text);
    }
    // Defaults: gapless on, normalise off (owner decision 2026-11-30),
    // Normal speed, both interruption switches on.
    expect(_on(tester, 'Gapless playback'), isTrue);
    expect(_on(tester, 'Normalise volume'), isFalse);
    expect(_on(tester, 'Resume after a call'), isTrue);
    expect(_on(tester, 'Pause when headphones disconnect'), isTrue);
    expect(
      tester
          .widget<OffbeatSegmentedControl<double?>>(
            find.byType(OffbeatSegmentedControl<double?>),
          )
          .selected,
      1.0,
    );
  });

  testWidgets('Crossfade: the slider stores the length and on / off; the '
      'left end turns it off and keeps the length', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _open(tester);
    final store = s.container.read(settingsRepositoryProvider);

    await _tapSlider(tester, 0.75);
    await s.settleData();
    expect((store.crossfadeEnabled, store.crossfadeSeconds), (true, 9));
    expect(_slider(tester).value, 9);
    expect(find.text('9 s'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(OffbeatSliderRow)),
      isSemantics(label: 'Crossfade', value: '9 seconds', isSlider: true),
    );

    await _tapSlider(tester, 0);
    await s.settleData();
    expect((store.crossfadeEnabled, store.crossfadeSeconds), (false, 9));
    expect(find.text('Off'), findsNWidgets(2));

    await _tapSlider(tester, 0.99);
    await s.settleData();
    expect((store.crossfadeEnabled, store.crossfadeSeconds), (true, 12));
  });

  testWidgets('Crossfade: a drag moves the value under the finger and '
      'stores once, when it ends', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _open(tester);
    final store = s.container.read(settingsRepositoryProvider);
    final row = find.byType(OffbeatSliderRow);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    final track = tester.getRect(
      find.descendant(of: row, matching: find.byType(CustomPaint)).last,
    );
    final gesture = await tester.startGesture(
      Offset(track.left + 2, track.center.dy),
    );
    await gesture.moveTo(Offset(track.left + track.width / 4, track.center.dy));
    await tester.pump();
    await gesture.moveTo(Offset(track.left + track.width / 2, track.center.dy));
    await tester.pump();
    expect(find.text('6 s'), findsOneWidget, reason: 'shown while dragging');
    expect(store.crossfadeEnabled, isFalse, reason: 'not stored yet');
    await gesture.up();
    await s.settleData();
    expect((store.crossfadeEnabled, store.crossfadeSeconds), (true, 6));
  });

  testWidgets('Crossfade: screen-reader steps of one second', (tester) async {
    final semantics = tester.ensureSemantics();
    final s = await _open(tester);
    final store = s.container.read(settingsRepositoryProvider);
    final node = tester.getSemantics(find.byType(OffbeatSliderRow));
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await s.settleData();
    expect((store.crossfadeEnabled, store.crossfadeSeconds), (true, 1));
    expect(_slider(tester).value, 1);
    semantics.dispose();
  });

  testWidgets('a speed step is stored and plays at once', (tester) async {
    final s = await _open(tester);
    await _tap(tester, find.text('1.25×'));
    await s.settleData();

    expect(s.container.read(playbackSpeedSettingProvider), 1.25);
    expect(s.container.read(settingsRepositoryProvider).playbackSpeed, 1.25);
    expect(s.app.engine.speed, 1.25);
    expect(
      tester
          .widget<OffbeatSegmentedControl<double?>>(
            find.byType(OffbeatSegmentedControl<double?>),
          )
          .selected,
      1.25,
    );

    await _tap(tester, find.text('Normal'));
    await s.settleData();
    expect(s.app.engine.speed, 1.0);
  });

  testWidgets('a speed stored some other way selects no step', (tester) async {
    final s = await _open(tester);
    await s.container.read(playbackSpeedSettingProvider.notifier).set(2.0);
    await s.settleData();
    expect(
      tester
          .widget<OffbeatSegmentedControl<double?>>(
            find.byType(OffbeatSegmentedControl<double?>),
          )
          .selected,
      isNull,
    );
    expect(s.app.engine.speed, 2.0);
  });

  testWidgets('the switches are stored at once (playback follows: '
      '`playback_settings_providers_test.dart`)', (tester) async {
    final s = await _open(tester);
    final store = s.container.read(settingsRepositoryProvider);

    await _tap(tester, _switch('Normalise volume'));
    await s.settleData();
    expect(store.normaliseVolume, isTrue);
    expect(_on(tester, 'Normalise volume'), isTrue);

    await _tap(tester, _switch('Gapless playback'));
    await s.settleData();
    expect(store.gapless, isFalse);

    await _tap(tester, _switch('Resume after a call'));
    await s.settleData();
    expect(store.resumeAfterCall, isFalse);

    await _tap(tester, _switch('Pause when headphones disconnect'));
    await s.settleData();
    expect(store.pauseOnHeadphonesDisconnect, isFalse);
  });

  group('Mono audio (WI-058, ADR-011)', () {
    Finder mono() => find.byType(PlaybackMonoRow);

    testWidgets('shows the phone\'s setting and opens Accessibility '
        'settings; reads it again on return', (tester) async {
      final s = await _open(tester);
      await tester.ensureVisible(mono());
      await tester.pumpAndSettle();
      expect(tester.widget<PlaybackMonoRow>(mono()).value, isFalse);
      expect(tester.getSize(mono()).height, greaterThanOrEqualTo(56));
      expect(
        tester.getSemantics(mono()),
        isSemantics(
          label: 'Mono audio',
          hint: 'Opens Accessibility settings',
          isLink: true,
          hasToggledState: true,
          isToggled: false,
          hasTapAction: true,
          isFocusable: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );

      await tester.tap(mono());
      await s.settleData();
      expect(s.app.mono.opened, 1);
      expect(
        s.container.read(settingsRepositoryProvider).normaliseVolume,
        isFalse,
        reason: 'nothing stored by the app',
      );

      // Turned on in Accessibility settings; the app comes back.
      s.app.mono.state = true;
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await s.settleData();
      expect(tester.widget<PlaybackMonoRow>(mono()).value, isTrue);
    });

    testWidgets('a phone that does not tell: a row that opens the settings', (
      tester,
    ) async {
      final s = await LibraryApp.launch(tester, AppMode.studio);
      s.app.mono.state = null;
      s.router.go(_playback);
      await s.settleData();
      expect(mono(), findsNothing);
      final row = find.widgetWithText(OffbeatNavRow, 'Mono audio');
      await _tap(tester, row);
      await s.settleData();
      expect(s.app.mono.opened, 1);
    });
  });

  testWidgets('Back returns to Settings', (tester) async {
    final s = await _open(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await s.settleData();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(PlaybackSettingsPage), findsNothing);
  });

  testWidgets(
    'Simple has no S-51: Studio\'s location opens Simple Settings, whose '
    'switches reach playback',
    (tester) async {
      final s = await LibraryApp.launch(tester, AppMode.simple);
      s.router.go('/x/home/playback');
      await s.settleData();
      expect(s.location(), settingsLocation(AppMode.simple));
      expect(find.byType(PlaybackSettingsPage), findsNothing);

      await _tap(tester, _switch('Normalise volume'));
      await s.settleData();
      expect(
        s.container.read(settingsRepositoryProvider).normaliseVolume,
        isTrue,
      );
      await _tap(tester, _switch('Gapless playback'));
      await s.settleData();
      expect(s.container.read(settingsRepositoryProvider).gapless, isFalse);
    },
  );

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at $size, text ×$scale', (tester) async {
        setScreen(tester, size, scale);
        await _open(tester);
        expect(tester.takeException(), isNull);
        for (final text in [
          'Normalise volume',
          '1.5×',
          'Pause when headphones disconnect',
          'Mono audio',
        ]) {
          final target = find.text(text);
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          expect(target.hitTestable(), findsOneWidget, reason: text);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
