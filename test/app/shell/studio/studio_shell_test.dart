// WI-029 session 1: the Studio shell around its five tabs: the dock on the
// playback providers (the same reading as Simple's, DockPlaybackBuilder),
// the status-bar icons per theme (owner decision 2026-12-01, BACKLOG item
// from WI-026), tab switching. The app on fakes, fictional queue items only.
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/shells/shared/dock_playback.dart';
import 'package:offbeat_music/app/shells/studio/studio_dock.dart';
import 'package:offbeat_music/app/shells/studio/studio_shell.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../routes/support.dart';
import '../../startup/fake_startup.dart';

/// A fictional queue item (no real music).
MediaItem item(int n) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Test Artist',
  album: 'Test Album',
  duration: const Duration(minutes: 3),
  extras: {OffbeatMediaItems.uriKey: 'content://media/external/audio/$n'},
);

FakeStartup _startup({ThemeMode theme = ThemeMode.dark}) => FakeStartup(
  storedSettings: {
    'settings.firstRunComplete': true,
    'settings.appMode': AppMode.studio.name,
    'settings.themeMode': theme.name,
  },
);

/// The status-bar style the shell asks for.
SystemUiOverlayStyle _statusBarStyle(WidgetTester tester) => tester
    .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .descendant(
            of: find.byType(StudioShell),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    )
    .value;

/// Reduce motion for this test, so it can settle.
void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  test('one "for a moment" for both modes: 3 s', () {
    expect(trackTitleDuration, const Duration(seconds: 3));
  });

  group('status-bar icons per theme', () {
    for (final (theme, icons) in [
      (ThemeMode.dark, Brightness.light),
      (ThemeMode.light, Brightness.dark),
    ]) {
      testWidgets('${theme.name} theme: ${icons.name} icons', (tester) async {
        _reduceMotion(tester);
        final (:container, :router) = await launchApp(
          tester,
          startup: _startup(theme: theme),
        );
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/x/home');
        expect(find.byType(StudioShell), findsOneWidget);
        final style = _statusBarStyle(tester);
        expect(style.statusBarIconBrightness, icons);
        expect(
          style.statusBarBrightness,
          icons == Brightness.dark ? Brightness.light : Brightness.dark,
        );
      });
    }
  });

  group('the dock in the shell', () {
    testWidgets('12 px from the sides and 22 px from the bottom', (
      tester,
    ) async {
      _reduceMotion(tester);
      await launchApp(tester, startup: _startup());
      await tester.pumpAndSettle();
      final screen = tester.getSize(find.byType(StudioShell));
      final dock = tester.getRect(find.byType(StudioDock));
      expect(dock.left, 12);
      expect(dock.right, screen.width - 12);
      expect(dock.bottom, screen.height - 22);
    });

    testWidgets('above a taller system navigation bar', (tester) async {
      _reduceMotion(tester);
      tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 3);
      addTearDown(tester.view.resetViewPadding);
      await launchApp(tester, startup: _startup());
      await tester.pumpAndSettle();
      final screen = tester.getSize(find.byType(StudioShell));
      expect(
        tester.getRect(find.byType(StudioDock)).bottom,
        screen.height - 48,
      );
    });

    testWidgets('nothing queued: navigation only', (tester) async {
      _reduceMotion(tester);
      await launchApp(tester, startup: _startup());
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Main'), findsOneWidget);
      for (final label in ['Home', 'Search', 'Library', 'Studio', 'You']) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
      expect(find.bySemanticsLabel(RegExp('^Open player')), findsNothing);
      expect(find.bySemanticsLabel('Play'), findsNothing);
      expect(find.bySemanticsLabel('Next track'), findsNothing);
    });

    testWidgets('follows the queue: track, play / pause, previous, next', (
      tester,
    ) async {
      _reduceMotion(tester);
      final app = _startup();
      await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      final handler = app.handler;

      await handler.setQueue([item(1), item(2), item(3)], startIndex: 1);
      await handler.play();
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Open player. Song 2 by Test Artist'),
        findsOneWidget,
      );
      expect(find.text('Song 2'), findsOneWidget);
      expect(find.text('Test Artist'), findsOneWidget);
      expect(find.bySemanticsLabel('Pause'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Pause'));
      await tester.pumpAndSettle();
      expect(handler.playbackState.value.playing, isFalse);
      expect(find.bySemanticsLabel('Play'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Next track'));
      await tester.pumpAndSettle();
      expect(handler.mediaItem.value?.id, 'ms:3');
      // At the start of the track: back to the previous one (WI-024's 3 s
      // rule).
      await tester.tap(find.bySemanticsLabel('Previous track'));
      await tester.pumpAndSettle();
      expect(handler.mediaItem.value?.id, 'ms:2');

      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pumpAndSettle();
      expect(handler.playbackState.value.playing, isTrue);

      // Stop the play recorder's and session keeper's ticks.
      await handler.pause();
      await tester.pumpAndSettle();
    });

    testWidgets('the progress line follows the position', (tester) async {
      _reduceMotion(tester);
      final app = _startup();
      await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      await app.handler.setQueue([item(1)]);
      await app.handler.seek(const Duration(seconds: 90));
      await tester.pumpAndSettle();
      final line = find.descendant(
        of: find.byType(StudioDock),
        matching: find.byType(FractionallySizedBox),
      );
      final played = tester.getSize(
        find.descendant(of: line, matching: find.byType(ColoredBox)),
      );
      // Half of 3:00.
      expect(played.width, closeTo(tester.getSize(line).width / 2, 1));
    });
  });

  group('track changed', () {
    testWidgets('"Now playing" under the new title for 3 s, then the '
        'artist', (tester) async {
      _reduceMotion(tester);
      final app = _startup();
      await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      final handler = app.handler;

      // A queue starting from nothing is not a change.
      await handler.setQueue([item(1), item(2), item(3)], startIndex: 1);
      await handler.play();
      await tester.pumpAndSettle();
      expect(find.text('Now playing'), findsNothing);

      await handler.skipToNext();
      await tester.pump();
      // The 120 ms fade (reduce motion), then the switcher drops the old.
      const fade = Duration(milliseconds: 200);
      await tester.pump(fade);
      await tester.pump();
      expect(find.text('Song 3'), findsOneWidget);
      expect(find.text('Song 2'), findsNothing);
      expect(find.text('Now playing'), findsOneWidget);
      expect(find.text('Test Artist'), findsNothing);
      // The tabs stay.
      expect(find.bySemanticsLabel('Search'), findsOneWidget);

      await tester.pump(
        trackTitleDuration - fade - const Duration(milliseconds: 100),
      );
      expect(find.text('Now playing'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Now playing'), findsNothing);
      expect(find.text('Test Artist'), findsOneWidget);

      await handler.pause();
      await tester.pumpAndSettle();
    });
  });

  group('tabs', () {
    testWidgets('five tabs; each keeps its stack; the open tab goes to its '
        'root', (tester) async {
      _reduceMotion(tester);
      final haptics = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final (:container, :router) = await launchApp(
        tester,
        startup: _startup(),
      );
      await tester.pumpAndSettle();
      String location() => router.state.uri.path;
      Future<void> tapTab(String label) async {
        await tester.tap(find.bySemanticsLabel(label));
        await tester.pumpAndSettle();
      }

      expect(location(), '/x/home');
      router.go('/x/search/album/7');
      await tester.pumpAndSettle();

      await tapTab('Studio');
      expect(location(), '/x/studio');
      await tapTab('You');
      expect(location(), '/x/you');
      await tapTab('Library');
      expect(location(), '/x/library');
      await tapTab('Search');
      expect(location(), '/x/search/album/7', reason: 'kept its stack');
      await tapTab('Home');
      expect(location(), '/x/home');
      expect(haptics, List.filled(5, 'HapticFeedbackType.selectionClick'));

      router.go('/x/home/album/7');
      await tester.pumpAndSettle();
      // The open tab again: its first screen, no tick.
      await tapTab('Home');
      expect(location(), '/x/home');
      expect(haptics, hasLength(5));
    });
  });

  group('gestures', () {
    Finder inFlight() => find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_SleeveInFlight',
    );

    /// The corner radius the flying sleeve is clipped to.
    double flightRadius(WidgetTester tester) =>
        (tester
                    .widget<ClipRRect>(
                      find
                          .descendant(
                            of: inFlight(),
                            matching: find.byType(ClipRRect),
                          )
                          .first,
                    )
                    .borderRadius
                as BorderRadius)
            .topLeft
            .x;

    testWidgets('tapping the track: the square sleeve grows into the large '
        'sleeve above the open tab; Back returns', (tester) async {
      // Paused, so the test can settle with animations on.
      final app = _startup();
      final (:container, :router) = await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      await app.handler.setQueue([item(1), item(2)]);
      router.go('/x/library');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Song 1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      // Starts as the dock's sleeve: 40 px, 6 px corners (not round).
      expect(inFlight(), findsOneWidget);
      expect(tester.getSize(inFlight()).width, closeTo(40, 1));
      expect(flightRadius(tester), closeTo(6, 0.1));
      await tester.pump(const Duration(milliseconds: 180));
      final mid = tester.getSize(inFlight()).width;
      expect(mid, inExclusiveRange(40, 310));
      expect(flightRadius(tester), inExclusiveRange(6, 10));
      await tester.pumpAndSettle();
      expect(inFlight(), findsNothing);
      expect(router.state.uri.path, '/x/library/now-playing');
      expect(find.byType(NowPlayingPage), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(inFlight(), findsOneWidget, reason: 'flies back to the dock');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/x/library');
      expect(find.byType(NowPlayingPage), findsNothing);
    });

    testWidgets('reduce motion: no flight, a 120 ms fade', (tester) async {
      _reduceMotion(tester);
      final app = _startup();
      final (:container, :router) = await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      await app.handler.setQueue([item(1), item(2)]);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Song 1'));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        expect(inFlight(), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/x/home/now-playing');
    });

    testWidgets('swiping the mini-player: left plays the next track, right '
        'the previous one', (tester) async {
      _reduceMotion(tester);
      final app = _startup();
      await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      final handler = app.handler;
      await handler.setQueue([item(1), item(2), item(3)], startIndex: 1);
      await tester.pumpAndSettle();

      final link = find.bySemanticsLabel(RegExp('^Open player'));
      await tester.drag(link, const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(handler.mediaItem.value?.id, 'ms:3');
      await tester.drag(link, const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(handler.mediaItem.value?.id, 'ms:2');
      // Not far or fast enough: nothing.
      await tester.drag(link, const Offset(-40, 0));
      await tester.pumpAndSettle();
      expect(handler.mediaItem.value?.id, 'ms:2');
      // Let the "Now playing" moment run out.
      await tester.pump(trackTitleDuration);
      await tester.pumpAndSettle();
    });
  });
}
