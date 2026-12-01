import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/tokens/motion.dart';
import '../features/home/presentation/simple/simple_home_page.dart';
import '../features/home/presentation/studio/studio_home_page.dart';
import 'debug/gallery_page.dart';
import '../features/settings/data/settings_providers.dart';
import '../features/settings/domain/settings_values.dart';
import 'first_run/choose_mode_page.dart';
import 'first_run/launch_page.dart';
import 'first_run/music_access_page.dart';
import 'first_run/welcome_page.dart';
import 'placeholder_pages.dart';
import 'routes.dart';
import 'routes/redirects.dart';
import 'routes/shell_routes.dart';
import 'shells/simple/simple_shell.dart';
import 'shells/studio/studio_shell.dart';
import 'startup/app_startup.dart';

part 'router.g.dart';

/// The app's single [GoRouter].
///
/// First run (WI-026): `/start` is S-01 Launch, which replaces itself with
/// Welcome (or, after first run, the chosen mode's Home) once the app has
/// started. Welcome fades in, then S-06 Choose your mode and S-03 Music
/// access; these stay outside both shells.
///
/// The two shells (ADR-003, WI-027): `/s/...` Simple and `/x/...` Studio,
/// each a `StatefulShellRoute.indexedStack` with every screen of the route
/// table (`routes/route_table.dart`) below every tab ([shellRoute]). The
/// shells and most pages are placeholders until WI-028 onwards.
///
/// Redirects ([AppRedirects]): the `offbeat://now-playing` deep link opens
/// Now Playing in the stored mode's shell; until start-up and first run are
/// finished every other location goes to `/start`; a location in the other
/// mode's shell goes to the same screen in the stored mode's shell.
///
/// Debug builds also have the component gallery at [GalleryPage.location]
/// (WI-018); release and profile builds leave the route, and the gallery
/// code, out.
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final redirects = AppRedirects();
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.start,
    redirect: (context, state) => redirects.redirect(
      state.uri,
      isReady: () => ref.read(appReadyProvider).hasValue,
      firstRunComplete: () => ref.read(firstRunCompleteSettingProvider),
      mode: () => ref.read(appModeSettingProvider),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.start,
        builder: (context, state) => const LaunchPage(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        pageBuilder: (context, state) =>
            fadeInPage(context, state, const WelcomePage()),
      ),
      GoRoute(
        path: AppRoutes.chooseMode,
        builder: (context, state) => const ChooseModePage(),
      ),
      GoRoute(
        path: AppRoutes.musicAccess,
        builder: (context, state) => const MusicAccessPage(),
      ),
      shellRoute(
        AppMode.simple,
        rootNavigatorKey: rootNavigatorKey,
        home: modeHome,
        builder: (context, state, navigationShell) =>
            SimpleShell(navigationShell: navigationShell),
      ),
      shellRoute(
        AppMode.studio,
        rootNavigatorKey: rootNavigatorKey,
        home: modeHome,
        builder: (context, state, navigationShell) =>
            StudioShell(navigationShell: navigationShell),
      ),
      if (kDebugMode)
        GoRoute(
          path: GalleryPage.location,
          builder: (context, state) => GalleryPage.fromUri(state.uri),
        ),
    ],
    errorBuilder: (context, state) =>
        RouteErrorPage(location: state.uri.toString()),
  );
  ref.onDispose(router.dispose);
  return router;
}

/// A page that fades in over the one it replaces: 220 ms with the design's
/// curve, or the 120 ms fade when the system asks to reduce motion
/// (`design-direction.md` §6). Launch → Welcome share the glow, so only the
/// content changes.
Page<void> fadeInPage(BuildContext context, GoRouterState state, Widget child) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final duration = reduceMotion ? OffbeatMotion.micro : OffbeatMotion.standard;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
          opacity: reduceMotion
              ? animation
              : CurvedAnimation(parent: animation, curve: OffbeatMotion.curve),
          child: child,
        ),
    child: child,
  );
}

/// The Home of [mode]: the Home tab's page and the miniature on S-06 (which
/// renders this same widget, `mode-question.md` §6.5): [SimpleHomePage]
/// (WI-030) and [StudioHomePage] (WI-031). Both read the shared Home
/// controller (`features/home/presentation/shared`).
Widget modeHome(AppMode mode) => switch (mode) {
  AppMode.simple => const SimpleHomePage(),
  AppMode.studio => const StudioHomePage(),
};
