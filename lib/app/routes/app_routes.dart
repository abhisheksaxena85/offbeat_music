import '../../features/settings/domain/settings_values.dart';
import 'route_table.dart';

/// Route locations (ADR-003): `/start` first run, `/s` Simple shell,
/// `/x` Studio shell. The screens inside the shells are in [ShellScreens].
abstract final class AppRoutes {
  /// S-01 Launch: shown from the first frame while the app starts.
  static const start = '/start';

  /// S-02 Welcome.
  static const welcome = '/start/welcome';

  /// S-06 Choose your mode.
  static const chooseMode = '/start/mode';

  /// S-03 Music access, in the mode just chosen.
  static const musicAccess = '/start/access';

  static const simpleHome = '/s/home';
  static const studioHome = '/x/home';

  /// The shell of [mode]: `/s` or `/x`.
  static String shell(AppMode mode) => switch (mode) {
    AppMode.simple => '/s',
    AppMode.studio => '/x',
  };

  /// The root of [tab] in [mode]'s shell, e.g. `/x/library`.
  static String tab(AppMode mode, ShellTab tab) {
    assert(tab.isIn(mode), '${tab.name} is not a ${mode.name} tab');
    return '${shell(mode)}/${tab.segment}';
  }

  /// The Home of [mode]: [simpleHome] or [studioHome].
  static String home(AppMode mode) => tab(mode, ShellTab.home);

  /// Now Playing in [mode]'s shell, above its Home: where the
  /// `offbeat://now-playing` deep link opens.
  static String nowPlaying(AppMode mode) =>
      ShellScreens.nowPlaying.locationUnder(home(mode));
}
