import '../../features/settings/domain/settings_values.dart';
import 'app_routes.dart';

/// Deep links into the app (ADR-003). One so far: `offbeat://now-playing`
/// (the notification and the home-screen widgets, WI-050) opens Now Playing
/// in the stored mode's shell, above its Home ([AppRoutes.nowPlaying]).
///
/// Android passes the whole URI to the router, as the initial location on a
/// cold start and as a pushed route while the app runs. A cold start has to
/// go through S-01 Launch, which starts the app; the link is remembered and
/// followed when Launch moves on to the Home. Until first run is finished
/// the link opens `/start`, like any other location (WI-027 AC1).
final class DeepLinks {
  /// The scheme registered in `android/app/src/main/AndroidManifest.xml`.
  static const scheme = 'offbeat';

  /// The host of the Now Playing link (`offbeat://now-playing`).
  static const nowPlayingHost = 'now-playing';

  /// A cold-start Now Playing link waiting for Launch to finish.
  bool _nowPlayingPending = false;

  static bool isNowPlaying(Uri uri) =>
      uri.scheme == scheme && uri.host == nowPlayingHost;

  /// The router's redirect for [uri], or null to leave it alone.
  ///
  /// [isReady] says whether start-up has finished; [firstRunComplete] and
  /// [mode] read the settings store and are only called once it has.
  String? redirect(
    Uri uri, {
    required bool Function() isReady,
    required bool Function() firstRunComplete,
    required AppMode? Function() mode,
  }) {
    if (isNowPlaying(uri)) {
      if (!isReady()) {
        _nowPlayingPending = true;
        return AppRoutes.start;
      }
      return _nowPlayingIn(firstRunComplete(), mode()) ?? AppRoutes.start;
    }
    if (_nowPlayingPending && isReady()) {
      // The first place start-up goes to after a cold-start link: follow
      // the link if that is the Home, otherwise (Welcome) drop it.
      _nowPlayingPending = false;
      final current = mode();
      if (current != null && uri.path == AppRoutes.home(current)) {
        return _nowPlayingIn(firstRunComplete(), current);
      }
    }
    return null;
  }

  static String? _nowPlayingIn(bool firstRunComplete, AppMode? mode) =>
      firstRunComplete && mode != null ? AppRoutes.nowPlaying(mode) : null;
}
