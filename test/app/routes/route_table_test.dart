// The route table (WI-027): every route of both shells resolves to its
// placeholder, screens above the shell sit on the root navigator, each tab
// keeps its own stack, and the table covers `screen-inventory.md`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/placeholder_pages.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/simple/simple_shell.dart';
import 'package:offbeat_music/app/shells/studio/studio_shell.dart';
import 'package:offbeat_music/features/history/presentation/shared/you_page.dart';
import 'package:offbeat_music/features/home/presentation/simple/simple_home_page.dart';
import 'package:offbeat_music/features/home/presentation/studio/studio_home_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/artist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/add_to_playlist.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/tag_editor_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_info_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_options.dart';
import 'package:offbeat_music/features/library/presentation/shared/folders_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/genre_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/smart_playlist_page.dart';
import 'package:offbeat_music/features/history/presentation/shared/history_page.dart';
import 'package:offbeat_music/features/history/presentation/shared/listening_stats_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/equalizer_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyric_share_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/car_mode_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/output_sheet.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/sleep_timer_sheet.dart';
import 'package:offbeat_music/features/player/presentation/shared/studio_hub_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_page.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_page.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/appearance_page.dart';
import 'package:offbeat_music/features/settings/presentation/shared/playback_settings_page.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_page.dart';

import 'support.dart';

/// Every screen ID in `screen-inventory.md` (46 entries).
const inventory = [
  'S-01', 'S-02', 'S-03', 'S-04', 'S-05', 'S-06', //
  'S-10', 'S-11', 'S-12', 'S-13', 'S-14', 'S-15', //
  'S-20', 'S-21', 'S-22', 'S-23', 'S-24', 'S-25', 'S-26', //
  'S-30', 'S-31', 'S-32', 'S-33', 'S-34', 'S-35', 'S-36', 'S-37', //
  'S-38', 'S-39', 'S-40', //
  'S-50', 'S-51', 'S-52', 'S-53', 'S-54', //
  'S-60', 'S-61', 'S-62', 'S-63', //
  'S-70', 'S-71', 'S-72', 'S-73', 'S-74', 'S-75', 'S-76',
];

/// Inventory entries without a route of their own (WI-027 "Route table").
const withoutRoute = {
  'S-04', 'S-05', 'S-25', 'S-74', // deferred: streaming, accounts (ADR-008)
  'S-31', // the dock is part of each shell
  'S-70', 'S-71', // system surfaces: lock screen, home-screen widget
  'S-72', 'S-73', 'S-75', // states inside Library, Search, lists
  'S-76', // the light theme, not a screen
};

/// First run: `/start/...`, outside both shells (WI-026).
const firstRun = {'S-01', 'S-02', 'S-03', 'S-06'};

/// Entries Variant A (Simple) does not have, or has only inside Settings
/// (S-51, S-61), by the inventory's A column; minus [withoutRoute].
const studioOnly = {
  'S-14', 'S-15', 'S-23', 'S-24', 'S-26', 'S-37', 'S-38', 'S-39', 'S-40', //
  'S-50', 'S-51', 'S-52', 'S-53', 'S-54', 'S-61', 'S-62',
};

void main() {
  late GoRouter router;
  late ProviderContainer container;

  Future<void> launch(WidgetTester tester) async {
    (:container, :router) = await launchApp(tester, mode: AppMode.simple);
    await tester.pumpAndSettle();
  }

  List<({String location, bool aboveShell})> locationsOf(AppMode mode) =>
      shellLocations(router, mode: mode);

  testWidgets('every route of both shells resolves to its page (a '
      'placeholder, a Home, Search, Library, Album, Artist, Playlist or '
      'the playlist editor)', (tester) async {
    await launch(tester);
    final rootNavigator = router.configuration.navigatorKey.currentState;

    for (final mode in AppMode.values) {
      // A location in the other mode's shell redirects (session 2).
      await container.read(appModeSettingProvider.notifier).set(mode);
      final locations = locationsOf(mode);
      for (final (:location, :aboveShell) in locations) {
        router.go(location);
        await tester.pumpAndSettle();

        expect(router.state.uri.path, location);
        expect(find.byType(RouteErrorPage), findsNothing, reason: location);
        // Both Homes are built (WI-030, WI-031), both modes' Search and
        // Results (WI-032), Library (WI-033), Album and Artist (WI-034; the
        // test's id 7 is no album or artist, so they show as gone), Playlist
        // (WI-035; no playlist 7 either), New and Edit playlist and Add to
        // playlist (a sheet; WI-035), Now Playing (WI-036), Track options and
        // Sleep timer (sheets; WI-038), Settings and Appearance (WI-039); every other route is still a
        // placeholder. WI-040: the Studio tab is its hub, You its page.
        final searchTab = AppRoutes.tab(mode, ShellTab.search);
        final libraryTab = AppRoutes.tab(mode, ShellTab.library);
        final page = location == AppRoutes.home(AppMode.simple)
            ? find.byType(SimpleHomePage)
            : location == AppRoutes.home(AppMode.studio)
            ? find.byType(StudioHomePage)
            : location == searchTab
            ? find.byType(SearchPage)
            : location.endsWith('/results')
            ? find.byType(SearchResultsPage)
            : location == libraryTab
            ? find.byType(LibraryPage)
            : location == AppRoutes.tab(AppMode.studio, ShellTab.studio)
            ? find.byType(StudioHubPage)
            : location == AppRoutes.tab(AppMode.studio, ShellTab.you)
            ? find.byType(YouPage)
            : location.endsWith('/album/7')
            ? find.byType(AlbumPage)
            : location.endsWith('/artist/7')
            ? find.byType(ArtistPage)
            : location.endsWith('/playlist/7')
            ? find.byType(PlaylistPage)
            : location.endsWith('/new-playlist') ||
                  location.endsWith('/playlist/7/edit')
            ? find.byType(PlaylistEditorPage)
            : location.endsWith('/add-to-playlist')
            ? find.byType(AddToPlaylistSheet)
            : location.endsWith('/track/7')
            ? find.byType(TrackOptionsSheet)
            : location.endsWith('/sleep-timer')
            ? find.byType(SleepTimerSheet)
            // WI-044: Output, Studio only, a sheet.
            : location.endsWith('/output')
            ? find.byType(OutputSheet)
            : location.endsWith('/now-playing')
            ? find.byType(NowPlayingPage)
            // WI-039: Settings, both modes.
            : location.endsWith('/settings')
            ? find.byType(SettingsPage)
            : location.endsWith('/appearance')
            ? find.byType(AppearancePage)
            // WI-041: the Equalizer, Studio only.
            : location.endsWith('/equalizer')
            ? find.byType(EqualizerPage)
            // WI-042: Playback settings, Studio only.
            : location.endsWith('/playback')
            ? find.byType(PlaybackSettingsPage)
            : location.endsWith('/now-playing/up-next') ||
                  location.endsWith('/now-playing/lyrics') ||
                  location.endsWith('/car-mode/up-next')
            ? find.byType(UpNextSheet)
            // WI-044: Car mode, Studio only (Up Next opens over it).
            : location.endsWith('/car-mode')
            ? find.byType(CarModePage)
            // WI-060: Visualizer, Studio only (hidden before, ADR-008).
            : location.endsWith('/visualizer')
            ? find.byType(VisualizerPage)
            // WI-045: Folders, Studio only.
            : location.endsWith('/folders')
            ? find.byType(FoldersPage)
            // WI-045: History, Studio only.
            : location.endsWith('/history')
            ? find.byType(HistoryPage)
            // WI-048: Listening stats, Studio only.
            : location.endsWith('/stats')
            ? find.byType(ListeningStatsPage)
            // WI-049: the Lyric share card, Studio only, above the shell.
            : location.endsWith('/lyrics/share')
            ? find.byType(LyricSharePage)
            // WI-045: Genre and mood, Studio only.
            : location.endsWith('/genre/7')
            ? find.byType(GenrePage)
            // WI-046: Track info, Studio only, above the shell.
            : location.endsWith('/track/7/info')
            ? find.byType(TrackInfoPage)
            // WI-046: the tag editor, Studio only, above the shell.
            : location.endsWith('/track/7/tags')
            ? find.byType(TagEditorPage)
            // WI-047: Smart playlist (S-52), Studio only: new, and the
            // rules of a playlist (no playlist 7: shown as gone).
            : location.endsWith('/new-smart-playlist') ||
                  location.endsWith('/playlist/7/rules')
            ? find.byType(SmartPlaylistPage)
            : find.byWidgetPredicate(
                (w) => w is RoutePlaceholderPage && w.location == location,
              );
        expect(page, findsOneWidget, reason: location);
        expect(
          find.byType(switch (mode) {
            AppMode.simple => SimpleShell,
            AppMode.studio => StudioShell,
          }, skipOffstage: false),
          findsOneWidget,
          reason: '$location is inside the ${mode.name} shell',
        );
        expect(
          identical(Navigator.of(tester.element(page)), rootNavigator),
          aboveShell,
          reason: aboveShell
              ? '$location covers the shell'
              : '$location is inside its tab',
        );
      }
    }
  });

  test('every screen sits below every tab of its shell', () {
    // The screens of [mode] and, below each, its own (WI-044: Up Next
    // below Car mode exists in Studio only, as Car mode does).
    int count(List<ShellScreen> screens, AppMode mode) => screens
        .where((s) => s.isIn(mode))
        .fold(0, (n, s) => n + 1 + count(s.children, mode));
    int perTab(AppMode mode) => 1 + count(ShellScreens.all, mode);

    // 16 screens below each of 3 tabs; 36 below each of 5 (WI-060: + the
    // Visualizer below the tab and below Now Playing).
    expect(perTab(AppMode.simple), 17);
    expect(perTab(AppMode.studio), 37);
    expect(ShellTab.of(AppMode.simple), [
      ShellTab.home,
      ShellTab.search,
      ShellTab.library,
    ]);
    expect(ShellTab.of(AppMode.studio), ShellTab.values);
  });

  testWidgets('the router has 3 × 17 Simple and 5 × 37 Studio locations', (
    tester,
  ) async {
    await launch(tester);
    expect(locationsOf(AppMode.simple), hasLength(3 * 17));
    expect(locationsOf(AppMode.studio), hasLength(5 * 37));
    // The same screen has the same path below the same tab in both shells.
    final simple = {for (final l in locationsOf(AppMode.simple)) l.location};
    final studio = {for (final l in locationsOf(AppMode.studio)) l.location};
    for (final location in simple) {
      expect(studio, contains(location.replaceFirst('/s/', '/x/')));
    }
  });

  test('the route table covers the screen inventory', () {
    final tabIds = {for (final t in ShellTab.values) t.screenId};
    final screenIds = {
      for (final s in allScreens(ShellScreens.all)) s.screenId,
    };
    final routed = {...firstRun, ...tabIds, ...screenIds};

    expect(inventory, hasLength(46));
    expect(routed.intersection(withoutRoute), isEmpty);
    expect({...routed, ...withoutRoute}, inventory.toSet());

    final studioIds = {
      for (final t in ShellTab.values)
        if (t.studioOnly) t.screenId,
      for (final s in allScreens(ShellScreens.all))
        if (s.studioOnly) s.screenId,
    };
    expect(studioIds, studioOnly);
  });

  testWidgets('each tab keeps its own stack', (tester) async {
    await launch(tester);
    final album = ShellScreens.album.locationUnder(
      AppRoutes.tab(AppMode.simple, ShellTab.library),
      {'albumId': '7'},
    );
    router.go(album);
    await tester.pumpAndSettle();
    router.go(AppRoutes.simpleHome);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.simpleHome);

    tester
        .widget<SimpleShell>(find.byType(SimpleShell))
        .navigationShell
        .goBranch(ShellTab.library.index);
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/s/library/album/7');
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/s/library');
  });

  test('locations fill and encode their parameters', () {
    expect(
      ShellScreens.genre.locationUnder('/x/search', {'genre': 'Drum & Bass'}),
      '/x/search/genre/Drum%20%26%20Bass',
    );
    expect(AppRoutes.nowPlaying(AppMode.studio), '/x/home/now-playing');
    expect(
      () => ShellScreens.album.locationUnder('/s/home'),
      throwsArgumentError,
    );
  });
}
