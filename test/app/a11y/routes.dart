// Every route of each mode with fictional parameters (WI-051): shared by
// the accessibility audit and the light-theme screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/playlists/data/drift_smart_playlist_rule_repository.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../features/library/data/seeded_library.dart';

/// The seed's smart playlist, "Late shift" (no rule stored in the seed).
const int smartPlaylistId = 4;

/// Stores a rule for [smartPlaylistId] (Liked is Yes, by title), so its
/// rules page shows the form rather than the "isn't here" state.
Future<void> seedSmartRule(WidgetTester tester, AppDatabase db) async {
  await tester.runAsync(
    () => DriftSmartPlaylistRuleRepository(db).save(
      SmartPlaylistRule(
        playlistId: smartPlaylistId,
        conditions: const [LikedCondition()],
        sort: SmartSort.title,
      ),
    ),
  );
}

/// The route's parameters: seeded album 0, artist 1, playlist 1 (Monday,
/// gently), track 0/0, Jazz.
final Map<String, String> _params = {
  'albumId': seedAlbumId(0).value,
  'artistId': seedArtistId(1).value,
  'playlistId': '1',
  'trackId': seedTrackId(0, 0).value,
  'genre': 'Jazz',
};

/// Every route of [mode]: each tab, then each screen (and its children)
/// below Home, with fictional parameters. Search results carry a query.
List<String> routesOf(AppMode mode) {
  final home = AppRoutes.home(mode);
  final routes = [
    for (final tab in ShellTab.of(mode)) AppRoutes.tab(mode, tab),
  ];
  void add(List<ShellScreen> screens, String base) {
    for (final screen in screens.where((s) => s.isIn(mode))) {
      if (screen == ShellScreens.searchResults) {
        routes.add(
          ShellScreens.searchResultsUnder(
            AppRoutes.tab(mode, ShellTab.search),
            query: 'salt',
          ),
        );
        continue;
      }
      final location = screen.locationUnder(base, _params);
      routes.add(location);
      add([
        for (final child in screen.children)
          if (child != ShellScreens.smartPlaylistRules) child,
      ], location);
      // A smart playlist's rules: below [smartPlaylistId], not playlist 1.
      if (screen == ShellScreens.playlist &&
          screen.children.contains(ShellScreens.smartPlaylistRules) &&
          ShellScreens.smartPlaylistRules.isIn(mode)) {
        routes.add(
          ShellScreens.smartPlaylistRules.locationUnder(
            screen.locationUnder(base, {
              ..._params,
              'playlistId': '$smartPlaylistId',
            }),
          ),
        );
      }
    }
  }

  add(ShellScreens.all, home);
  return routes;
}

/// First run, outside both shells (S-01 is checked while start-up waits).
const List<String> firstRunRoutes = [
  AppRoutes.start,
  AppRoutes.welcome,
  AppRoutes.chooseMode,
  AppRoutes.musicAccess,
];
