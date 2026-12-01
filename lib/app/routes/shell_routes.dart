import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/settings/domain/settings_values.dart';
import '../placeholder_pages.dart';
import 'app_routes.dart';
import 'route_table.dart';

/// Builds a shell around its tabs' navigators ([StatefulNavigationShell]).
typedef ShellBuilder = Widget Function(
  BuildContext context,
  GoRouterState state,
  StatefulNavigationShell navigationShell,
);

/// [mode]'s shell (ADR-003): one `StatefulShellRoute.indexedStack` with a
/// branch per tab ([ShellTab.of]), so each tab keeps its own stack. Every
/// screen of [ShellScreens.all] that [mode] has is registered below every
/// tab; screens shown above the shell go on [rootNavigatorKey].
///
/// [home] builds the Home tab's page; every other page is a
/// [RoutePlaceholderPage] until its screen's work item.
StatefulShellRoute shellRoute(
  AppMode mode, {
  required GlobalKey<NavigatorState> rootNavigatorKey,
  required ShellBuilder builder,
  required Widget Function(AppMode mode) home,
}) {
  return StatefulShellRoute.indexedStack(
    builder: builder,
    branches: [
      for (final tab in ShellTab.of(mode))
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.tab(mode, tab),
              builder: (context, state) => tab == ShellTab.home
                  ? home(mode)
                  : RoutePlaceholderPage(
                      location: state.uri.path,
                      screen: '${tab.screenId} ${tab.name}',
                    ),
              routes: _screenRoutes(
                mode,
                ShellScreens.all,
                rootNavigatorKey: rootNavigatorKey,
                aboveShell: false,
              ),
            ),
          ],
        ),
    ],
  );
}

List<RouteBase> _screenRoutes(
  AppMode mode,
  List<ShellScreen> screens, {
  required GlobalKey<NavigatorState> rootNavigatorKey,
  required bool aboveShell,
}) {
  return [
    for (final screen in screens)
      if (screen.isIn(mode))
        GoRoute(
          path: screen.path,
          parentNavigatorKey: aboveShell || screen.aboveShell
              ? rootNavigatorKey
              : null,
          builder: (context, state) => RoutePlaceholderPage(
            location: state.uri.path,
            screen: screen.label,
          ),
          routes: _screenRoutes(
            mode,
            screen.children,
            rootNavigatorKey: rootNavigatorKey,
            aboveShell: aboveShell || screen.aboveShell,
          ),
        ),
  ];
}
