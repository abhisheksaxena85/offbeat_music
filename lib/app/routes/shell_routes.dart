import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../design/tokens/motion.dart';
import '../../features/history/presentation/shared/history_page.dart';
import '../../features/history/presentation/shared/listening_stats_page.dart';
import '../../features/history/presentation/shared/you_page.dart';
import '../../features/library/presentation/shared/add_to_playlist.dart';
import '../../features/library/presentation/shared/album_page.dart';
import '../../features/library/presentation/shared/folders_page.dart';
import '../../features/library/presentation/shared/genre_page.dart';
import '../../features/library/presentation/shared/artist_page.dart';
import '../../features/library/presentation/shared/library_page.dart';
import '../../features/library/presentation/shared/playlist_editor_page.dart';
import '../../features/library/presentation/shared/playlist_page.dart';
import '../../features/library/presentation/shared/smart_playlist_page.dart';
import '../../features/library/presentation/shared/tag_editor_page.dart';
import '../../features/library/presentation/shared/track_info_page.dart';
import '../../features/library/presentation/shared/track_options.dart';
import '../../features/player/presentation/shared/equalizer_page.dart';
import '../../features/player/presentation/shared/lyric_share_page.dart';
import '../../features/player/presentation/shared/car_mode_page.dart';
import '../../features/player/presentation/shared/output_sheet.dart';
import '../../features/player/presentation/shared/now_playing_page.dart';
import '../../features/player/presentation/shared/sleep_timer_sheet.dart';
import '../../features/player/presentation/shared/studio_hub_page.dart';
import '../../features/player/presentation/shared/up_next_page.dart';
import '../../features/player/presentation/shared/up_next_parts.dart';
import '../../features/player/presentation/shared/visualizer_page.dart';
import '../../features/search/presentation/shared/search_page.dart';
import '../../features/settings/presentation/shared/appearance_page.dart';
import '../../features/settings/presentation/shared/playback_settings_page.dart';
import '../../features/settings/presentation/shared/settings_page.dart';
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
/// [home] builds the Home tab's page; the Search tab and Results are
/// Search's pages (WI-032); the Library tab is the Library (WI-033); Album
/// and Artist are their pages (WI-034); Playlist is its page (WI-035: an
/// app playlist, Liked songs or a daily mix), and so are New playlist and
/// Edit playlist, and Add to playlist (a sheet, WI-035); Now Playing is its
/// page (WI-036, above the shell); Up Next and Lyrics are one sheet over it
/// (WI-037), opened on either tab; Track options and Sleep timer are sheets
/// (WI-038); Settings and Appearance are their pages (WI-039); the Studio
/// and You tabs are their pages (WI-040); the Equalizer is its page
/// (WI-041); Output is a sheet and Car mode is its page (WI-044), with
/// Up Next over it; Track info and the tag editor are their pages (WI-046);
/// New smart playlist and a smart playlist's rules are S-52 (WI-047);
/// every other page is a [RoutePlaceholderPage] until its screen's work
/// item.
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
                  : tab == ShellTab.search
                  ? SearchPage(mode: mode)
                  : tab == ShellTab.library
                  ? LibraryPage(mode: mode)
                  : tab == ShellTab.studio
                  ? const StudioHubPage()
                  : tab == ShellTab.you
                  ? const YouPage()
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

/// [path] without its last segment: the tab a screen was opened in.
String _parentOf(String path) => path.substring(0, path.lastIndexOf('/'));

/// [path] without [screen]'s own segments (`album/:albumId`: two): where
/// the screen was opened, and where the screens it opens go.
String _baseOf(String path, ShellScreen screen) {
  var base = path;
  for (var i = '/'.allMatches(screen.path).length; i >= 0; i--) {
    base = _parentOf(base);
  }
  return base;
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
          builder: (context, state) => screen == ShellScreens.album
              ? AlbumPage(
                  mode: mode,
                  albumId: state.pathParameters['albumId']!,
                  base: _baseOf(state.uri.path, screen),
                )
              : screen == ShellScreens.artist
              ? ArtistPage(
                  mode: mode,
                  artistId: state.pathParameters['artistId']!,
                  base: _baseOf(state.uri.path, screen),
                )
              : screen == ShellScreens.playlist
              ? PlaylistPage(
                  mode: mode,
                  playlistId: state.pathParameters['playlistId']!,
                  base: _baseOf(state.uri.path, screen),
                )
              : screen == ShellScreens.newPlaylist
              ? PlaylistEditorPage(
                  mode: mode,
                  base: _baseOf(state.uri.path, screen),
                )
              : screen == ShellScreens.playlistEdit
              ? PlaylistEditorPage(
                  mode: mode,
                  base: _parentOf(state.uri.path),
                  playlistId: state.pathParameters['playlistId']!,
                )
              // WI-047: Smart playlist (S-52), Studio only: new, and a
              // smart playlist's rules below it.
              : screen == ShellScreens.newSmartPlaylist
              ? SmartPlaylistPage(base: _baseOf(state.uri.path, screen))
              : screen == ShellScreens.smartPlaylistRules
              ? SmartPlaylistPage(
                  base: _parentOf(state.uri.path),
                  playlistId: state.pathParameters['playlistId']!,
                )
              // WI-045: Folders (S-24), Studio only.
              : screen == ShellScreens.folders
              ? FoldersPage(base: _parentOf(state.uri.path))
              // WI-045: History (S-26), Studio only.
              : screen == ShellScreens.history
              ? const HistoryPage()
              // WI-048: Listening stats (S-62), Studio only.
              : screen == ShellScreens.listeningStats
              ? const ListeningStatsPage()
              // WI-045: Genre and mood (S-23), Studio only.
              : screen == ShellScreens.genre
              ? GenrePage(
                  genreId: state.pathParameters['genre']!,
                  base: _baseOf(state.uri.path, screen),
                )
              // WI-039: Settings (S-60), both modes.
              : screen == ShellScreens.settings
              ? SettingsPage(mode: mode, base: _parentOf(state.uri.path))
              : screen == ShellScreens.appearance
              ? const AppearancePage()
              // WI-042: Playback settings (S-51), Studio only.
              : screen == ShellScreens.playbackSettings
              ? const PlaybackSettingsPage()
              // WI-044: Car mode (S-40), Studio only.
              : screen == ShellScreens.carMode
              ? CarModePage(base: _parentOf(state.uri.path))
              // WI-060: Visualizer (S-39), Studio only, from the Studio
              // tab and Now Playing's tools.
              : screen == ShellScreens.visualizer
              ? VisualizerPage(base: _parentOf(state.uri.path))
              // WI-049: Lyric share card (S-38), Studio only, above the
              // shell, from the Lyrics tab's "Share lines".
              : screen == ShellScreens.lyricShareCard
              ? const LyricSharePage()
              // WI-041: Equalizer (S-50), Studio only.
              : screen == ShellScreens.equalizer
              ? EqualizerPage(base: _parentOf(state.uri.path))
              // WI-046: Track info (S-54), Studio only, above the shell;
              // its tag button opens the tag editor beside it.
              : screen == ShellScreens.trackInfo
              ? TrackInfoPage(
                  trackId: state.pathParameters['trackId']!,
                  openTagEditor: () => context.push(
                    ShellScreens.tagEditor.locationUnder(
                      _parentOf(state.uri.path),
                    ),
                  ),
                )
              // WI-046: Tag editor (S-53), Studio only, above the shell.
              : screen == ShellScreens.tagEditor
              ? TagEditorPage(trackId: state.pathParameters['trackId']!)
              : screen == ShellScreens.searchResults
              ? SearchResultsPage(
                  mode: mode,
                  base: _parentOf(state.uri.path),
                  query: state
                      .uri
                      .queryParameters[ShellScreens.searchQueryParameter],
                  genre: state
                      .uri
                      .queryParameters[ShellScreens.searchGenreParameter],
                )
              : RoutePlaceholderPage(
                  location: state.uri.path,
                  screen: screen.label,
                ),
          // WI-035: Add to playlist is a sheet over the screen below it.
          pageBuilder: screen == ShellScreens.trackOptions
              ? (context, state) => TrackOptionsSheetPage(
                  key: state.pageKey,
                  mode: mode,
                  trackId: state.pathParameters['trackId']!,
                  navigation: _trackOptionsNavigation(
                    GoRouter.of(context),
                    mode,
                    state.uri.path,
                  ),
                )
              : screen == ShellScreens.sleepTimer
              ? (context, state) =>
                    SleepTimerSheetPage(key: state.pageKey, mode: mode)
              // WI-044: Output (S-37), Studio only, a sheet.
              : screen == ShellScreens.outputDevice
              ? (context, state) => OutputSheetPage(key: state.pageKey)
              : screen == ShellScreens.addToPlaylist
              ? (context, state) => AddToPlaylistSheetPage(
                  key: state.pageKey,
                  trackId: state.pathParameters['trackId']!,
                )
              : screen == ShellScreens.upNext || screen == ShellScreens.lyrics
              ? (context, state) {
                  final nowPlaying = _parentOf(state.uri.path);
                  // WI-044: over Car mode, Up Next opens nothing further.
                  final overCarMode = nowPlaying.endsWith(
                    '/${ShellScreens.carMode.path}',
                  );
                  return UpNextSheetPage(
                    key: state.pageKey,
                    builder: (context) => UpNextSheet(
                      mode: mode,
                      tab: screen == ShellScreens.upNext
                          ? UpNextTab.upNext
                          : UpNextTab.lyrics,
                      navigation: overCarMode
                          ? const UpNextNavigation()
                          : UpNextNavigation(
                              openSleepTimer: () => context.push(
                                ShellScreens.sleepTimer.locationUnder(
                                  nowPlaying,
                                ),
                              ),
                              openLyricShare: mode != AppMode.studio
                                  ? null
                                  : () => context.push(
                                      ShellScreens.lyricShareCard.locationUnder(
                                        ShellScreens.lyrics.locationUnder(
                                          nowPlaying,
                                        ),
                                      ),
                                    ),
                            ),
                    ),
                  );
                }
              : screen == ShellScreens.nowPlaying
              ? (context, state) => nowPlayingPage(
                  context,
                  state,
                  NowPlayingPage(
                    mode: mode,
                    base: _baseOf(state.uri.path, screen),
                  ),
                )
              : null,
          routes: _screenRoutes(
            mode,
            screen.children,
            rootNavigatorKey: rootNavigatorKey,
            aboveShell: aboveShell || screen.aboveShell,
          ),
        ),
  ];
}

/// Where Track options at [location] (`…/track/<id>`, below a tab or
/// below Now Playing) goes (WI-038). Add to playlist, Track info and Edit
/// tags open above it (its children); the sleep timer takes its place; the
/// album and the artist open below the tab, in place of the sheet, or, from
/// Now Playing, closing the player (as its own links do).
TrackOptionsNavigation _trackOptionsNavigation(
  GoRouter router,
  AppMode mode,
  String location,
) {
  final base = _baseOf(location, ShellScreens.trackOptions);
  final fromPlayer = base.endsWith('/${ShellScreens.nowPlaying.path}');
  final tab = fromPlayer ? _parentOf(base) : base;
  void openInTab(String target) {
    if (fromPlayer) {
      router.go(target);
    } else {
      router
        ..pop()
        ..push(target);
    }
  }

  return TrackOptionsNavigation(
    close: router.pop,
    addToPlaylist: () =>
        router.push(ShellScreens.addToPlaylist.locationUnder(location)),
    openAlbum: (id) =>
        openInTab(ShellScreens.album.locationUnder(tab, {'albumId': id.value})),
    openArtist: (id) => openInTab(
      ShellScreens.artist.locationUnder(tab, {'artistId': id.value}),
    ),
    openSleepTimer: () => router
      ..pop()
      ..push(ShellScreens.sleepTimer.locationUnder(base)),
    openTrackInfo: mode != AppMode.studio
        ? null
        : () => router.push(ShellScreens.trackInfo.locationUnder(location)),
    openTagEditor: mode != AppMode.studio
        ? null
        : () => router.push(ShellScreens.tagEditor.locationUnder(location)),
  );
}

/// Now Playing's page (WI-028): it fades in over `motion-emphasis` (360 ms,
/// the design's curve) while the dock's sleeve grows into its large sleeve
/// (the Hero, `design-direction.md` §6 move 2); with reduce motion, a
/// 120 ms fade and no flight. The same both ways.
Page<void> nowPlayingPage(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final duration = reduceMotion ? OffbeatMotion.micro : OffbeatMotion.emphasis;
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
