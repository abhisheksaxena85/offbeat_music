import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/settings/data/settings_providers.dart';
import '../../features/settings/domain/settings_values.dart';
import '../router.dart';
import 'app_routes.dart';
import 'redirects.dart';

part 'mode_switch.g.dart';

/// Switches between Simple and Studio (ADR-003, WI-027): stores the mode,
/// then moves the person to the same screen in the other shell
/// ([locationInMode]), so Settings stays Settings (S-60's Mode switch,
/// WI-039). A screen the new mode does not have goes to its Home, or to
/// Settings for the pages Simple keeps there.
///
/// Playback is not touched: the audio handler lives outside the widget tree
/// (audio_service), so rebuilding the shell never reaches it.
///
/// The only way to change the mode after first run; setting
/// `appModeSettingProvider` directly would leave the person in the old
/// shell until the next navigation redirects them.
final class ModeSwitch {
  ModeSwitch({
    required this._router,
    required this._storeMode,
    required this._currentMode,
  });

  final GoRouter _router;
  final Future<void> Function(AppMode mode) _storeMode;
  final AppMode? Function() _currentMode;

  /// Stores [mode] and opens the current screen in its shell. Nothing
  /// happens when [mode] is already the stored one.
  Future<void> switchTo(AppMode mode) async {
    final from = _currentMode();
    if (from == mode) return;
    final location = _location();
    await _storeMode(mode);
    if (from == null ||
        !location.path.startsWith('${AppRoutes.shell(from)}/')) {
      // Not inside a shell (first run): nothing to move.
      return;
    }
    _router.go(locationInMode(location, mode) ?? AppRoutes.home(mode));
  }

  /// Where the person is: the top screen's location, including a screen
  /// opened with `push` (Home's Settings button pushes Settings; WI-039).
  /// `currentConfiguration.uri` leaves pushed screens out, so a switch from
  /// a pushed Settings would land on Home. Not `_router.state`: it throws on
  /// the error page (no match).
  Uri _location() {
    final config = _router.routerDelegate.currentConfiguration;
    final top = config.lastOrNull;
    return top is ImperativeRouteMatch ? top.matches.uri : config.uri;
  }
}

/// The app's [ModeSwitch].
@Riverpod(keepAlive: true)
ModeSwitch modeSwitch(Ref ref) => ModeSwitch(
  router: ref.watch(routerProvider),
  storeMode: (mode) => ref.read(appModeSettingProvider.notifier).set(mode),
  currentMode: () => ref.read(appModeSettingProvider),
);
