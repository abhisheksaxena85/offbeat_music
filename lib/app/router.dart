import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/tokens/motion.dart';
import 'debug/gallery_page.dart';
import '../features/settings/domain/settings_values.dart';
import 'first_run/choose_mode_page.dart';
import 'first_run/launch_page.dart';
import 'first_run/music_access_page.dart';
import 'first_run/welcome_page.dart';
import 'placeholder_pages.dart';
import 'routes.dart';

part 'router.g.dart';

/// The app's single [GoRouter].
///
/// First run (WI-026): `/start` is S-01 Launch, which replaces itself with
/// Welcome (or, after first run, the chosen mode's Home) once the app has
/// started. Welcome fades in, then S-06 Choose your mode and S-03 Music
/// access. The Homes are placeholders until WI-028 / WI-029; the shells and
/// mode redirects (ADR-003) arrive in WI-027 to WI-029.
///
/// Debug builds also have the component gallery at [GalleryPage.location]
/// (WI-018); release and profile builds leave the route, and the gallery
/// code, out.
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.start,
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
      for (final (location, mode) in const [
        (AppRoutes.simpleHome, AppMode.simple),
        (AppRoutes.studioHome, AppMode.studio),
      ])
        GoRoute(path: location, builder: (context, state) => modeHome(mode)),
      GoRoute(
        path: AppRoutes.musicAccess,
        builder: (context, state) => const MusicAccessPage(),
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

/// The Home of [mode]: the route's page and the miniature on S-06 (which
/// renders this same widget, `mode-question.md` §6.5). A placeholder until
/// the shells and Homes are built (WI-028 to WI-031).
Widget modeHome(AppMode mode) => RoutePlaceholderPage(
  location: switch (mode) {
    AppMode.simple => AppRoutes.simpleHome,
    AppMode.studio => AppRoutes.studioHome,
  },
);
