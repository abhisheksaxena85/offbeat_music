// WI-028 session 1: the Simple shell around its tabs: the dock on the
// playback providers, and the status-bar icons per theme (owner decision
// 2026-12-01). The app on fakes, fictional queue items only.
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/placeholder_pages.dart';
import 'package:offbeat_music/app/shells/shared/dock_playback.dart';
import 'package:offbeat_music/app/shells/simple/simple_dock.dart';
import 'package:offbeat_music/app/shells/simple/simple_shell.dart';
import 'package:offbeat_music/design/components/music/disc.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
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
    'settings.appMode': AppMode.simple.name,
    'settings.themeMode': theme.name,
  },
);

/// The status-bar style the shell asks for.
SystemUiOverlayStyle _statusBarStyle(WidgetTester tester) => tester
    .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .descendant(
            of: find.byType(SimpleShell),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    )
    .value;

/// Reduce motion for this test: the sleeve turns for as long as music
/// plays; with reduce motion it stands still, so the test can settle.
void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  group('status-bar icons per theme', () {
    for (final (theme, icons) in [
      (ThemeMode.dark, Brightness.light),
      (ThemeMode.light, Brightness.dark),
    ]) {
      testWidgets('${theme.name} theme: ${icons.name} icons', (tester) async {
        _reduceMotion(tester);
        await launchApp(tester, startup: _startup(theme: theme));
        await tester.pumpAndSettle();
        expect(find.byType(SimpleShell), findsOneWidget);
        final style = _statusBarStyle(tester);
        expect(style.statusBarIconBrightness, icons);
        // iOS reads the opposite: the bar's brightness.
        expect(
          style.statusBarBrightness,
          icons == Brightness.dark ? Brightness.light : Brightness.dark,
        );
      });
    }
  });

  group('the dock in the shell', () {
    testWidgets('16 px from the sides and 22 px from the bottom', (
      tester,
    ) async {
      _reduceMotion(tester);
      await launchApp(tester, startup: _startup());
      await tester.pumpAndSettle();
      final screen = tester.getSize(find.byType(SimpleShell));
      final dock = tester.getRect(find.byType(SimpleDock));
      expect(dock.left, 16);
      expect(dock.right, screen.width - 16);
      expect(dock.bottom, screen.height - 22);
    });

    testWidgets('above a taller system navigation bar', (tester) async {
      _reduceMotion(tester);
      tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 3);
      addTearDown(tester.view.resetViewPadding);
      await launchApp(tester, startup: _startup());
      await tester.pumpAndSettle();
      final screen = tester.getSize(find.byType(SimpleShell));
      // 48 logical px (three-button navigation) at the test's 3× pixels.
      expect(
        tester.getRect(find.byType(SimpleDock)).bottom,
        screen.height - 48,
      );
    });

    testWidgets('nothing queued: navigation only', (tester) async {
      _reduceMotion(tester);
      await launchApp(tester, startup: _startup());
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Main'), findsOneWidget);
      for (final label in ['Home', 'Search', 'Library']) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
      expect(find.byType(OffbeatDisc), findsNothing);
      expect(find.bySemanticsLabel('Play'), findsNothing);
      expect(find.bySemanticsLabel('Pause'), findsNothing);
    });

    testWidgets('follows the queue: track, playing or paused, play / pause', (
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
      final disc = tester.widget<OffbeatDisc>(find.byType(OffbeatDisc));
      expect(disc.playing, isTrue);
      expect(find.bySemanticsLabel('Pause'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Pause'));
      await tester.pumpAndSettle();
      expect(handler.playbackState.value.playing, isFalse);
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
      expect(
        tester.widget<OffbeatDisc>(find.byType(OffbeatDisc)).playing,
        isFalse,
      );

      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pumpAndSettle();
      expect(handler.playbackState.value.playing, isTrue);

      // Stop the play recorder's and session keeper's ticks.
      await handler.pause();
      await tester.pumpAndSettle();
    });
  });

  group('track changed', () {
    testWidgets('a new track shows its title for 3 s, then the tabs', (
      tester,
    ) async {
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
      // The 120 ms fade (reduce motion), then the switcher drops the tabs.
      const fade = Duration(milliseconds: 200);
      await tester.pump(fade);
      await tester.pump();
      expect(find.text('Now playing'), findsOneWidget);
      expect(find.text('Song 3'), findsOneWidget);
      expect(find.bySemanticsLabel('Search'), findsNothing);

      await tester.pump(
        trackTitleDuration - fade - const Duration(milliseconds: 100),
      );
      expect(find.text('Now playing'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('Now playing'), findsNothing);
      for (final label in ['Home', 'Search', 'Library']) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }

      await handler.pause();
      await tester.pumpAndSettle();
    });
  });

  group('tabs', () {
    testWidgets('each tab keeps its stack; the open tab goes to its root', (
      tester,
    ) async {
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

      expect(location(), '/s/home');
      router.go('/s/search/album/7');
      await tester.pumpAndSettle();

      await tapTab('Library');
      expect(location(), '/s/library');
      await tapTab('Search');
      expect(location(), '/s/search/album/7', reason: 'kept its stack');
      await tapTab('Home');
      expect(location(), '/s/home');
      await tapTab('Search');
      expect(location(), '/s/search/album/7');
      expect(haptics, List.filled(4, 'HapticFeedbackType.selectionClick'));

      // The open tab again: its first screen, no tick.
      await tapTab('Search');
      expect(location(), '/s/search');
      expect(haptics, hasLength(4));
    });
  });

  group('the sleeve opens Now Playing (Hero, 360 ms)', () {
    Finder inFlight() => find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_SleeveInFlight',
    );

    testWidgets('grows into the large sleeve above the open tab; Back '
        'returns', (tester) async {
      // Paused, so the sleeve stands still and the test can settle with
      // animations on.
      final app = _startup();
      final (:container, :router) = await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      await app.handler.setQueue([item(1), item(2)]);
      router.go('/s/search/album/7');
      await tester.pumpAndSettle();

      await tester.tap(find.byType(OffbeatDisc));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      // Starts round, as the dock's disc (WI-029: the start follows the
      // dock's sleeve; Studio's is square).
      final start = tester.getSize(inFlight()).width;
      final startRadius =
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
      expect(startRadius, closeTo(start / 2, 0.5));
      await tester.pump(const Duration(milliseconds: 179));
      // Mid-flight: bigger than the dock's 40 px, smaller than 310.
      expect(inFlight(), findsOneWidget);
      final mid = tester.getSize(inFlight()).width;
      expect(mid, inExclusiveRange(40, 310));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(inFlight(), findsNothing);

      expect(router.state.uri.path, '/s/search/now-playing');
      expect(find.byType(NowPlayingPlaceholderPage), findsOneWidget);
      final sleeve = find.descendant(
        of: find.byType(NowPlayingPlaceholderPage),
        matching: find.byType(Hero),
      );
      expect(tester.getSize(sleeve), const Size.square(310));
      expect(tester.getTopLeft(sleeve).dx, 20);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(inFlight(), findsOneWidget, reason: 'flies back to the dock');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/s/search/album/7');
      expect(find.byType(NowPlayingPlaceholderPage), findsNothing);
    });

    testWidgets('reduce motion: no flight, a 120 ms fade', (tester) async {
      _reduceMotion(tester);
      final app = _startup();
      final (:container, :router) = await launchApp(tester, startup: app);
      await tester.pumpAndSettle();
      await app.handler.setQueue([item(1), item(2)]);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(OffbeatDisc));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        expect(inFlight(), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/s/home/now-playing');
      expect(find.byType(NowPlayingPlaceholderPage), findsOneWidget);
    });
  });
}
