// Switching mode (WI-027 AC2, AC3): the mode is stored, the person lands on
// the same screen in the other shell (Settings stays Settings), and
// playback goes on untouched. Fictional queue items only, on the fake
// engine.
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/placeholder_pages.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/mode_switch.dart';
import 'package:offbeat_music/app/shells/simple/simple_shell.dart';
import 'package:offbeat_music/app/shells/studio/studio_shell.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_page.dart';

import '../startup/fake_startup.dart';
import 'support.dart';

/// A fictional queue item (no real music).
MediaItem item(int n) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Test Artist',
  album: 'Test Album',
  duration: const Duration(minutes: 3),
  extras: {OffbeatMediaItems.uriKey: 'content://media/external/audio/$n'},
);

void main() {
  late GoRouter router;
  late ProviderContainer container;

  String location() => router.state.uri.toString();

  Future<void> launch(
    WidgetTester tester,
    AppMode mode, {
    FakeStartup? startup,
  }) async {
    (:container, :router) = await launchApp(
      tester,
      mode: mode,
      startup: startup,
    );
    await tester.pumpAndSettle();
  }

  Future<void> switchTo(WidgetTester tester, AppMode mode) async {
    await container.read(modeSwitchProvider).switchTo(mode);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String location) async {
    router.go(location);
    await tester.pumpAndSettle();
  }

  /// S-60 at [location]: Settings' page (WI-039), or its placeholder in a
  /// mode whose layout is not built yet.
  Finder settingsPage(String location) => find.byWidgetPredicate(
    (w) =>
        (w is SettingsPage &&
            '${w.base}/settings' == location &&
            location.startsWith(AppRoutes.shell(w.mode))) ||
        (w is RoutePlaceholderPage &&
            w.screen == 'S-60 Settings' &&
            w.location == location),
  );

  group('AC3: Settings stays Settings', () {
    testWidgets('Simple → Studio → Simple', (tester) async {
      await launch(tester, AppMode.simple);
      await open(tester, '/s/home/settings');

      await switchTo(tester, AppMode.studio);
      expect(location(), '/x/home/settings');
      expect(settingsPage('/x/home/settings'), findsOneWidget);
      expect(find.byType(StudioShell), findsOneWidget);
      expect(find.byType(SimpleShell), findsNothing);
      expect(container.read(appModeSettingProvider), AppMode.studio);
      expect(
        container.read(settingsRepositoryProvider).appMode,
        AppMode.studio,
        reason: 'stored, so the next launch opens Studio',
      );

      await switchTo(tester, AppMode.simple);
      expect(location(), '/s/home/settings');
      expect(settingsPage('/s/home/settings'), findsOneWidget);
      expect(find.byType(SimpleShell), findsOneWidget);
      expect(
        container.read(settingsRepositoryProvider).appMode,
        AppMode.simple,
      );

      // Back from Settings goes to that shell's Home.
      router.pop();
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.simpleHome);
    });

    testWidgets('Settings opened from Studio\'s You tab lands on Simple '
        'Settings below Home, and comes back below Home', (tester) async {
      await launch(tester, AppMode.studio);
      await open(tester, '/x/you/settings');

      await switchTo(tester, AppMode.simple);
      expect(location(), '/s/home/settings');
      expect(settingsPage('/s/home/settings'), findsOneWidget);

      await switchTo(tester, AppMode.studio);
      expect(location(), '/x/home/settings');
    });

    testWidgets('Settings below Library stays below Library', (tester) async {
      await launch(tester, AppMode.studio);
      await open(tester, '/x/library/settings');

      await switchTo(tester, AppMode.simple);
      expect(location(), '/s/library/settings');
    });
  });

  group('AC2: playback is not touched', () {
    for (final (from, to, settings) in [
      (AppMode.simple, AppMode.studio, '/s/home/settings'),
      (AppMode.studio, AppMode.simple, '/x/you/settings'),
    ]) {
      testWidgets('switching ${from.name} → ${to.name} while playing', (
        tester,
      ) async {
        // Reduce motion: the Simple dock's sleeve turns for as long as music
        // plays (WI-028), so pumpAndSettle would never settle; with reduce
        // motion it stands still (owner decision 2026-12-01, WI-028).
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final app = FakeStartup(
          storedSettings: {
            'settings.firstRunComplete': true,
            'settings.appMode': from.name,
          },
        );
        await launch(tester, from, startup: app);
        final handler = app.handler;
        final engine = app.engine;
        await handler.setQueue([item(1), item(2), item(3)], startIndex: 1);
        await handler.play();
        await tester.pumpAndSettle();
        expect(handler.playbackState.value.playing, isTrue);

        final queue = handler.queue.value;
        final current = handler.mediaItem.value;
        final order = List.of(engine.playOrder);
        engine.calls.clear();

        await open(tester, settings);
        await switchTo(tester, to);
        await switchTo(tester, from);
        await switchTo(tester, to);

        expect(location(), '${AppRoutes.shell(to)}/home/settings');
        expect(engine.calls, isEmpty, reason: 'no stop, pause or new queue');
        expect(engine.disposed, isFalse);
        expect(handler.playbackState.value.playing, isTrue);
        expect(handler.queue.value, queue);
        expect(handler.mediaItem.value, current);
        expect(engine.playOrder, order);

        // Stop the play recorder's and session keeper's ticks.
        await handler.pause();
        await tester.pumpAndSettle();
      });
    }
  });

  group('other screens', () {
    testWidgets('a shared screen keeps its place', (tester) async {
      await launch(tester, AppMode.simple);
      await open(tester, '/s/search/results?q=Low%20Tide');

      await switchTo(tester, AppMode.studio);
      expect(location(), '/x/search/results?q=Low%20Tide');
    });

    testWidgets('a Studio-only screen goes to Simple Home, a settings page '
        'to Simple Settings', (tester) async {
      await launch(tester, AppMode.studio);
      await open(tester, '/x/studio/equalizer');
      await switchTo(tester, AppMode.simple);
      expect(location(), AppRoutes.simpleHome);

      await switchTo(tester, AppMode.studio);
      await open(tester, '/x/you/appearance');
      await switchTo(tester, AppMode.simple);
      expect(location(), '/s/home/settings');
    });

    testWidgets('switching to the stored mode does nothing', (tester) async {
      await launch(tester, AppMode.simple);
      await open(tester, '/s/library/album/7');

      await switchTo(tester, AppMode.simple);
      expect(location(), '/s/library/album/7');
      expect(router.canPop(), isTrue);
    });

    testWidgets('an unknown location in the old shell goes to the new Home', (
      tester,
    ) async {
      await launch(tester, AppMode.simple);
      await open(tester, '/s/unknown');
      expect(find.byType(RouteErrorPage), findsOneWidget);

      await switchTo(tester, AppMode.studio);
      expect(location(), AppRoutes.studioHome);
    });
  });
}
