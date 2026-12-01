// Shared by the routing tests (WI-027): the app on fakes, and every
// location the router has.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../startup/fake_startup.dart';

/// One launch of the app on fakes.
typedef LaunchedApp = ({ProviderContainer container, GoRouter router});

/// Starts the app on fakes. With [mode], first run is finished in that
/// mode; without, first run has not started. [platformRoute] is the initial
/// route the platform hands the app (a deep link, say). Pass [startup] to
/// keep a hand on the fakes (its stored settings then win over [mode]).
Future<LaunchedApp> launchApp(
  WidgetTester tester, {
  AppMode? mode,
  String? platformRoute,
  FakeStartup? startup,
}) async {
  if (platformRoute != null) {
    tester.platformDispatcher.defaultRouteNameTestValue = platformRoute;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  }
  final app =
      startup ??
      FakeStartup(
        storedSettings: {
          if (mode != null) ...{
            'settings.firstRunComplete': true,
            'settings.appMode': mode.name,
          },
        },
      );
  final container = ProviderContainer(overrides: app.overrides);
  addTearDown(() async {
    container.dispose();
    await app.dispose();
  });
  final router = container.read(routerProvider);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const OffbeatApp()),
  );
  return (container: container, router: router);
}

/// Every location below the shells [router] has, with each `:param` filled
/// in (`7`), and whether the route sits on the root navigator (above the
/// shell). Only [mode]'s shell when given.
List<({String location, bool aboveShell})> shellLocations(
  GoRouter router, {
  AppMode? mode,
}) => [
  for (final l in _locations(
    router.configuration.routes,
    rootKey: router.configuration.navigatorKey,
  ))
    if (AppMode.values.any(
      (m) =>
          (mode == null || m == mode) &&
          l.location.startsWith('${AppRoutes.shell(m)}/'),
    ))
      l,
];

List<({String location, bool aboveShell})> _locations(
  List<RouteBase> routes, {
  String parent = '',
  bool aboveShell = false,
  required GlobalKey<NavigatorState> rootKey,
}) {
  return [
    for (final route in routes)
      if (route is GoRoute) ...[
        if ((
              path: _path(parent, route.path),
              above: aboveShell || route.parentNavigatorKey == rootKey,
            )
            case (:final path, :final above)) ...[
          (
            location: path.replaceAllMapped(RegExp(r':(\w+)'), (_) => '7'),
            aboveShell: above,
          ),
          ..._locations(
            route.routes,
            parent: path,
            aboveShell: above,
            rootKey: rootKey,
          ),
        ],
      ] else if (route is ShellRouteBase)
        ..._locations(route.routes, parent: parent, rootKey: rootKey),
  ];
}

String _path(String parent, String path) =>
    path.startsWith('/') ? path : '$parent/$path';

/// [screens] and all their children, depth first.
Iterable<ShellScreen> allScreens(List<ShellScreen> screens) sync* {
  for (final screen in screens) {
    yield screen;
    yield* allScreens(screen.children);
  }
}
