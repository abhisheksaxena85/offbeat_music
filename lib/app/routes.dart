/// Route locations (ADR-003): `/start` first run, `/s` Simple shell,
/// `/x` Studio shell.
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
}
