// WI-060 session 2: the Visualizer (S-39, `B-S39-Visualizer`), Studio only,
// in the app on fakes: opened from the Studio tab and from Now Playing's
// tools, above the shell; the screen kept on while open; the spectra of
// the playing and the next song made while open and stopped when closed;
// the track line and play / pause; the waveform stand-in until the
// spectrum is made; the artboard's sizes, large text, the light theme's
// Ink button; Simple has no entry. Fictional data only.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/dock_parts.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/studio_hub_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_bars.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_page.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_visualizer_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../library/data/seeded_library.dart';
import '../now_playing_app.dart';
import '../now_playing_support.dart';

/// The app in Studio with the Visualizer opened from the Studio tab.
Future<NowPlayingApp> _openFromStudioTab(
  WidgetTester tester, {
  ThemeMode theme = ThemeMode.dark,
}) async {
  final app = await NowPlayingApp.launch(tester, AppMode.studio, theme: theme);
  app.router.go('/x/studio');
  await app.settleAll();
  final tile = find.text('Visualizer');
  await tester.scrollUntilVisible(
    tile,
    100,
    scrollable: find
        .descendant(
          of: find.byType(StudioHubPage),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await app.settleAll();
  expect(find.byType(VisualizerPage), findsOneWidget);
  return app;
}

Uri _uri(int album, int n) => Uri.parse(seedTrack(album, n).uri);

VisualizerBarsState _bars(WidgetTester tester) =>
    tester.state<VisualizerBarsState>(find.byType(VisualizerBars));

void main() {
  testWidgets('the Studio tab opens it above the shell: the track line, '
      'play / pause, close; the screen stays on and the playing song\'s '
      'spectrum, then the next one\'s, is made; closing stops both', (
    tester,
  ) async {
    useScreen(tester, artboardPhone);
    final app = await _openFromStudioTab(tester);
    expect(app.location(), '/x/studio/visualizer');
    final track = app.container.read(nowPlayingTrackProvider)!;
    expect(find.text(track.title), findsOneWidget);
    expect(find.text(track.artist), findsOneWidget);
    expect(find.bySemanticsLabel('Close visualizer'), findsOneWidget);
    expect(find.bySemanticsLabel('Play'), findsOneWidget);
    expect(app.screen.on, isTrue);
    // No dock above the shell.
    expect(find.byType(OffbeatDockSurface), findsNothing);

    // The playing song first, then the next (WI-059's scheduler).
    await _until(tester, () => app.spectra.asked.isNotEmpty);
    expect(app.spectra.asked, [_uri(0, 0)]);
    app.spectra.release(_uri(0, 0));
    await _until(tester, () => app.spectra.asked.length == 2);
    expect(app.spectra.asked, [_uri(0, 0), _uri(1, 0)]);
    await _until(
      tester,
      () => app.container.read(visualizerFeedProvider).spectrum != null,
    );

    await tester.tap(find.bySemanticsLabel('Close visualizer'));
    await app.settleAll();
    expect(app.location(), '/x/studio');
    expect(app.screen.on, isFalse);
    expect(app.spectra.cancels, greaterThan(0), reason: 'the next one');
  });

  testWidgets('Now Playing\'s Visualizer tool opens it above Now Playing; '
      'close comes back there', (tester) async {
    useScreen(tester, artboardPhone);
    final app = await NowPlayingApp.launch(tester, AppMode.studio);
    await app.open();
    await tester.tap(
      find.descendant(
        of: find.byType(StudioTool),
        matching: find.text('Visualizer'),
      ),
    );
    await app.settleAll();
    expect(app.location(), '/x/home/now-playing/visualizer');
    expect(find.byType(VisualizerPage), findsOneWidget);
    expect(app.screen.on, isTrue);
    await tester.tap(find.bySemanticsLabel('Close visualizer'));
    await app.settleAll();
    expect(app.location(), '/x/home/now-playing');
    expect(find.byType(NowPlayingPage), findsOneWidget);
    expect(app.screen.on, isFalse);
  });

  testWidgets('play / pause plays: the bars move with the waveform until '
      'the spectrum is made, then cross-fade to it; paused they rest', (
    tester,
  ) async {
    useScreen(tester, artboardPhone);
    final app = await _openFromStudioTab(tester);
    expect(_bars(tester).sampling, isFalse, reason: 'paused and resting');
    await _until(tester, () => app.spectra.asked.isNotEmpty);
    // A third into the song, where the fictional waveform is not silent.
    final length = app.container.read(nowPlayingTrackProvider)!.duration;
    await app.container.read(nowPlayingActionsProvider).seek(length ~/ 3);
    await app.settleAll();

    await tester.tap(find.bySemanticsLabel('Play'));
    // Playing: frames are drawn, so the test pumps them one by one.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.bySemanticsLabel('Pause'), findsOneWidget);
    expect(_bars(tester).sampling, isTrue);
    final motion = _bars(tester).motion;
    expect(motion.spectrumMix, 0, reason: 'not made yet');
    expect(motion.levels[11], greaterThan(0));
    expect(
      motion.levels.every((l) => l <= 0.32),
      isTrue,
      reason: 'the waveform at low height',
    );

    app.spectra.release(_uri(0, 0));
    await _until(
      tester,
      () => app.container.read(visualizerFeedProvider).spectrum != null,
      settle: false,
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(motion.spectrumMix, 1);
    // FakeSpectra: every band at 200 / 255, raised to the power 1.5.
    expect(motion.levels[0], closeTo(0.695, 0.02));

    await tester.tap(find.bySemanticsLabel('Pause'));
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(motion.settled, isTrue);
    expect(_bars(tester).sampling, isFalse);
  });

  testWidgets("the artboard's sizes on its 390 × 844 phone", (tester) async {
    useScreen(tester, artboardPhone);
    await _openFromStudioTab(tester);
    final close = tester.getRect(
      find.descendant(
        of: find.byType(OffbeatIconButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(close.size, const Size(44, 44));
    // The 48 px target sits 8 from the right edge, at the top (this app
    // harness has no status bar).
    expect(close.right, 390 - 8 - 2);
    expect(close.top, 2);
    final play = tester.getRect(find.byType(OffbeatPlayPauseButton));
    expect(play.size, const Size(60, 60));
    expect(play.right, 390 - 20);
    final title = find.descendant(
      of: find.byType(StudioVisualizerView),
      matching: find.byType(Text),
    );
    expect(tester.widget<Text>(title.first).style?.fontSize, 26);
    expect(tester.getRect(title.first).left, 20);
    // The bars fill the space between, 24 of them, centred.
    final bars = tester.getRect(find.byType(VisualizerBars));
    expect(bars.width, 390);
    expect(bars.top, close.bottom + 2);
    expect(bars.height, greaterThan(VisualizerBars.maxBarHeight));
  });

  for (final (size, scale) in [
    (const Size(360, 640), 2.0),
    (const Size(320, 568), 1.0),
  ]) {
    testWidgets('fits a ${size.width.toInt()} × ${size.height.toInt()} '
        'phone at text scale $scale; targets ≥ 48', (tester) async {
      setScreen(tester, size, scale);
      await _openFromStudioTab(tester);
      expect(tester.takeException(), isNull);
      for (final target in [
        find.bySemanticsLabel('Close visualizer'),
        find.bySemanticsLabel('Play'),
      ]) {
        final rect = tester.getRect(target);
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getSize(find.byType(VisualizerBars)).height,
        greaterThan(0),
      );
      expect(VisualizerBars.widthScaleOf(size.width), lessThanOrEqualTo(1));
    });
  }

  testWidgets('light theme: the play button is Ink with a Bone glyph', (
    tester,
  ) async {
    useScreen(tester, artboardPhone);
    await _openFromStudioTab(tester, theme: ThemeMode.light);
    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(OffbeatPlayPauseButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final fill = (container.decoration! as ShapeDecoration).color;
    expect(fill, OffbeatColors.light.text1);
  });

  testWidgets('Simple has no Visualizer: none among Now Playing\'s '
      'controls, and its location goes back to Simple', (tester) async {
    useScreen(tester, artboardPhone);
    final app = await NowPlayingApp.launch(tester, AppMode.simple);
    await app.open();
    expect(find.text('Visualizer'), findsNothing);
    app.router.go('/x/studio/visualizer');
    await app.settleAll();
    expect(find.byType(VisualizerPage), findsNothing);
    expect(app.location(), startsWith('/s/'));
  });
}

/// [size] logical pixels at text scale [scale].
void setScreen(WidgetTester tester, Size size, double scale) {
  useScreen(tester, size);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Lets the app's I/O and frames run until [done] holds (up to 100 rounds):
/// the scheduler reads the library and the cache folder before it asks.
/// With [settle] false only single frames are pumped (bars moving).
Future<void> _until(
  WidgetTester tester,
  bool Function() done, {
  bool settle = true,
}) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }
  expect(done(), isTrue);
}
