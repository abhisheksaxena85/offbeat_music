import '../../features/settings/domain/settings_values.dart';
import 'app_routes.dart';
import 'deep_links.dart';
import 'route_table.dart';

/// The router's top-level redirect (ADR-003, WI-027), in this order:
///
/// 1. Deep links ([DeepLinks]).
/// 2. First run (`/start/...`) and, in debug builds, `/debug/...` stay
///    where they are: S-01 Launch decides Welcome or the chosen Home once
///    the app has started (WI-026).
/// 3. Start-up not finished, or first run not finished → `/start`.
/// 4. A location in the other mode's shell → the same screen in the stored
///    mode's shell ([locationInMode]).
final class AppRedirects {
  final _deepLinks = DeepLinks();

  /// Where the router goes instead of [uri], or null to stay.
  ///
  /// [isReady] says whether start-up has finished; [firstRunComplete] and
  /// [mode] read the settings store and are only called once it has.
  String? redirect(
    Uri uri, {
    required bool Function() isReady,
    required bool Function() firstRunComplete,
    required AppMode? Function() mode,
  }) {
    final link = _deepLinks.redirect(
      uri,
      isReady: isReady,
      firstRunComplete: firstRunComplete,
      mode: mode,
    );
    if (link != null) return link;

    final path = uri.path;
    if (_isFirstRun(path) || path.startsWith('/debug/')) return null;
    if (!isReady() || !firstRunComplete()) return AppRoutes.start;
    final current = mode();
    return current == null ? null : locationInMode(uri, current);
  }

  static bool _isFirstRun(String path) =>
      path == AppRoutes.start || path.startsWith('${AppRoutes.start}/');
}

/// [uri], a location in one shell, as a location in [mode]'s shell, or null
/// when it already is in it, is not in a shell, or names no screen (the
/// router then shows its error page).
///
/// The tab and the screens below it are kept (`/x/library/album/7` →
/// `/s/library/album/7`, query included). Simple has no Studio or You tab:
/// their screens move below Simple's Home. A path with a Studio-only screen
/// becomes, in Simple, that tab's Settings for the pages Simple keeps inside
/// Settings ([ShellScreen.inSimpleSettings]) and Simple Home for the rest
/// (WI-027 AC4, table in WI-027 §9).
String? locationInMode(Uri uri, AppMode mode) {
  final segments = uri.pathSegments;
  if (segments.length < 2) return null;
  final from = _shellNamed(segments[0]);
  if (from == null || from == mode) return null;
  final tab = _tabNamed(segments[1]);
  if (tab == null || !tab.isIn(from)) return null;
  final below = segments.sublist(2);
  final screens = ShellScreens.match(below);
  if (screens == null || !screens.every((s) => s.isIn(from))) return null;

  final targetTab = tab.isIn(mode) ? tab : ShellTab.home;
  final base = AppRoutes.tab(mode, targetTab);
  final missing = screens.where((s) => !s.isIn(mode)).firstOrNull;
  if (missing == null) {
    // The shell and tab segments are plain ASCII, so the encoded rest of
    // the path starts right after them.
    final rest = uri.path.substring('/${segments[0]}/${segments[1]}'.length);
    return uri.replace(path: '$base$rest').toString();
  }
  return missing.inSimpleSettings
      ? ShellScreens.settings.locationUnder(base)
      : AppRoutes.home(mode);
}

AppMode? _shellNamed(String segment) {
  for (final mode in AppMode.values) {
    if (AppRoutes.shell(mode) == '/$segment') return mode;
  }
  return null;
}

ShellTab? _tabNamed(String segment) {
  for (final tab in ShellTab.values) {
    if (tab.segment == segment) return tab;
  }
  return null;
}
