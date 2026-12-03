// The redirects (WI-027 AC1, AC4): until start-up and first run are
// finished every location goes to `/start`; a location in the other mode's
// shell goes to the same screen in the stored mode's shell; Studio-only
// screens opened in Simple go to Simple Home, or to Settings for the pages
// Simple keeps inside Settings (table in WI-027 §9).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/first_run/launch_page.dart';
import 'package:offbeat_music/app/placeholder_pages.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/redirects.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_page.dart';

import 'support.dart';

/// The redirect of [location] with start-up ready, first run as given and
/// [mode] stored.
String? redirectOf(
  String location, {
  bool ready = true,
  bool firstRunComplete = true,
  AppMode? mode,
}) => AppRedirects().redirect(
  Uri.parse(location),
  isReady: () => ready,
  firstRunComplete: () => firstRunComplete,
  mode: () => mode,
);

const firstRunLocations = [
  AppRoutes.start,
  AppRoutes.welcome,
  AppRoutes.chooseMode,
  AppRoutes.musicAccess,
];

/// AC4: Studio-only locations opened in Simple (WI-027 §9).
const studioOnlyInSimple = {
  '/x/studio': '/s/home',
  '/x/you': '/s/home',
  '/x/studio/equalizer': '/s/home',
  '/x/home/equalizer': '/s/home',
  '/x/search/genre/7': '/s/home',
  '/x/library/folders': '/s/home',
  '/x/home/history': '/s/home',
  '/x/you/stats': '/s/home',
  '/x/library/new-smart-playlist': '/s/home',
  '/x/library/playlist/7/rules': '/s/home',
  '/x/home/now-playing/output': '/s/home',
  '/x/home/now-playing/lyrics/share': '/s/home',
  '/x/library/track/7/info': '/s/home',
  '/x/home/now-playing/track/7/tags': '/s/home',
  '/x/studio/car-mode': '/s/home',
  '/x/library/appearance': '/s/library/settings',
  '/x/search/playback': '/s/search/settings',
  '/x/you/appearance': '/s/home/settings',
  '/x/studio/playback': '/s/home/settings',
  // Shared screens below Studio's own tabs move below Simple's Home.
  '/x/you/settings': '/s/home/settings',
  '/x/studio/sleep-timer': '/s/home/sleep-timer',
  '/x/you/album/7': '/s/home/album/7',
};

void main() {
  group('AC1: first run', () {
    testWidgets('until first run is finished, every shell location and an '
        'unknown one go to /start', (tester) async {
      final (:router, container: _) = await launchApp(
        tester,
        mode: AppMode.simple,
      );
      final locations = shellLocations(router);
      // WI-044: + Car mode's Up Next; WI-060: + the Visualizer ×2.
      expect(locations, hasLength(51 + 185));

      for (final (:location, aboveShell: _) in [
        ...locations,
        (location: '/s/unknown', aboveShell: false),
        (location: '/', aboveShell: false),
      ]) {
        expect(
          redirectOf(location, firstRunComplete: false),
          AppRoutes.start,
          reason: location,
        );
        expect(
          redirectOf(location, ready: false, firstRunComplete: false),
          AppRoutes.start,
          reason: '$location before start-up',
        );
      }
    });

    test('first run itself and the debug gallery stay where they are', () {
      for (final location in [...firstRunLocations, '/debug/gallery']) {
        expect(redirectOf(location, firstRunComplete: false), isNull);
        expect(
          redirectOf(location, ready: false, firstRunComplete: false),
          isNull,
        );
        expect(redirectOf(location, mode: AppMode.studio), isNull);
      }
    });

    test('start-up not finished: the settings are not read', () {
      expect(
        AppRedirects().redirect(
          Uri.parse('/s/home'),
          isReady: () => false,
          firstRunComplete: () => fail('read before start-up'),
          mode: () => fail('read before start-up'),
        ),
        AppRoutes.start,
      );
    });

    testWidgets('in the app: a shell location before first run is finished '
        'goes to Launch, which moves on to Welcome', (tester) async {
      final (:router, container: _) = await launchApp(tester);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.welcome);

      router.go('/s/library/album/7');
      await tester.pumpAndSettle();

      // Launch (already started) replaced itself with Welcome at once.
      expect(router.state.uri.path, AppRoutes.welcome);
      expect(router.canPop(), isFalse);
      expect(find.byType(RoutePlaceholderPage), findsNothing);
    });

    testWidgets('in the app: a cold start at a shell location goes through '
        'Launch to the Home', (tester) async {
      final (:router, container: _) = await launchApp(
        tester,
        mode: AppMode.studio,
        platformRoute: '/x/library/album/7',
      );
      expect(router.state.uri.path, AppRoutes.start);
      expect(find.byType(LaunchPage), findsOneWidget);

      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.studioHome);
    });
  });

  group('AC1: the other mode\'s shell', () {
    testWidgets('every route that exists in both shells maps /x ↔ /s', (
      tester,
    ) async {
      final (:router, container: _) = await launchApp(
        tester,
        mode: AppMode.simple,
      );
      final simple = {
        for (final l in shellLocations(router, mode: AppMode.simple))
          l.location,
      };
      final studio = {
        for (final l in shellLocations(router, mode: AppMode.studio))
          l.location,
      };

      var both = 0;
      for (final location in simple) {
        final inStudio = location.replaceFirst('/s/', '/x/');
        expect(studio, contains(inStudio));
        expect(redirectOf(inStudio, mode: AppMode.simple), location);
        expect(redirectOf(location, mode: AppMode.studio), inStudio);
        // Already in the stored mode's shell: stays.
        expect(redirectOf(location, mode: AppMode.simple), isNull);
        expect(redirectOf(inStudio, mode: AppMode.studio), isNull);
        both++;
      }
      expect(both, 51);
    });

    test('the query and encoded parameters are kept', () {
      expect(
        redirectOf('/x/search/results?q=Low%20Tide', mode: AppMode.simple),
        '/s/search/results?q=Low%20Tide',
      );
      expect(
        redirectOf('/s/home/album/A%2FB', mode: AppMode.studio),
        '/x/home/album/A%2FB',
      );
    });

    test('a location that names no screen is left to the error page', () {
      for (final location in [
        '/x/unknown',
        '/x/home/unknown',
        '/x/home/album',
        '/s/studio',
        '/s/home/equalizer',
        '/s',
      ]) {
        expect(redirectOf(location, mode: AppMode.simple), isNull);
        expect(redirectOf(location, mode: AppMode.studio), isNull);
      }
    });
  });

  group('AC4: Studio-only routes opened in Simple', () {
    test('follow the table in WI-027 §9', () {
      for (final MapEntry(key: studio, value: simple)
          in studioOnlyInSimple.entries) {
        expect(
          redirectOf(studio, mode: AppMode.simple),
          simple,
          reason: studio,
        );
      }
    });

    testWidgets('every Studio location lands on a Simple location', (
      tester,
    ) async {
      final (:router, container: _) = await launchApp(
        tester,
        mode: AppMode.simple,
      );
      final simple = {
        for (final l in shellLocations(router, mode: AppMode.simple))
          l.location,
      };
      final studio = shellLocations(router, mode: AppMode.studio);

      var keptScreen = 0;
      for (final (:location, aboveShell: _) in studio) {
        final target = redirectOf(location, mode: AppMode.simple);
        expect(simple, contains(target), reason: location);
        // The same screens below the same tab, or below Home for Studio's
        // own tabs.
        final kept = location
            .replaceFirst(RegExp('^/x/(studio|you)'), '/x/home')
            .replaceFirst('/x/', '/s/');
        if (target == kept) keptScreen++;
      }
      // 51 shared locations, plus Studio's and You's tab roots (→ Home)
      // and the 16 shared screens below each, keep their screen; the other
      // 100 go to Simple Home or Settings (WI-044: + Car mode's Up Next ×5;
      // WI-060: + the Visualizer below the tab and Now Playing ×5).
      expect(studio, hasLength(185));
      expect(keptScreen, 51 + 2 * 17);
    });

    testWidgets('in the app', (tester) async {
      final (:router, :container) = await launchApp(
        tester,
        mode: AppMode.simple,
      );
      await tester.pumpAndSettle();

      router.go('/x/studio/equalizer');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.simpleHome);

      router.go('/x/you/appearance');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/s/home/settings');
      // S-60 is built (WI-039).
      expect(
        find.byWidgetPredicate(
          (w) => w is SettingsPage && w.mode == AppMode.simple,
        ),
        findsOneWidget,
      );

      router.go('/x/library/album/7');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/s/library/album/7');

      await container.read(appModeSettingProvider.notifier).set(AppMode.studio);
      router.go('/s/library/album/7');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/x/library/album/7');
    });
  });
}
