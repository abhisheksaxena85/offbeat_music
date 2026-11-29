import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'placeholder_pages.dart';
import 'routes.dart';

part 'router.g.dart';

/// The app's single [GoRouter].
///
/// WI-014 skeleton: three placeholder routes and an error page. The shells,
/// first-run and mode redirects (ADR-003) arrive in WI-026 to WI-029.
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.start,
    routes: [
      for (final location in const [
        AppRoutes.start,
        AppRoutes.simpleHome,
        AppRoutes.studioHome,
      ])
        GoRoute(
          path: location,
          builder: (context, state) => RoutePlaceholderPage(location: location),
        ),
    ],
    errorBuilder: (context, state) =>
        RouteErrorPage(location: state.uri.toString()),
  );
  ref.onDispose(router.dispose);
  return router;
}
