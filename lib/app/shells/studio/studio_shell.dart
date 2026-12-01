import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design/components/music/fade.dart';
import '../../../design/components/music/sleeve_hero.dart';
import '../../../features/player/data/playback_providers.dart';
import '../../../features/settings/domain/settings_values.dart';
import '../../routes/app_routes.dart';
import '../../routes/route_table.dart';
import '../shared/dock_playback.dart';
import '../shared/docked_shell_frame.dart';
import 'studio_dock.dart';

/// The Studio mode shell (ADR-003): Home, Search, Library, Studio and You,
/// each tab with its own stack ([navigationShell]), under the dock: the
/// mini-player above the five-tab bar ([StudioDock]).
///
/// [DockedShellFrame] (shared with Simple) carries the playing track's
/// accent, sets the status-bar icons per theme, and places the dock 12 px
/// from the sides and 22 px from the bottom over the 210 px fade.
class StudioShell extends StatelessWidget {
  const StudioShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => DockedShellFrame(
    body: navigationShell,
    sideMargin: StudioDock.sideMargin,
    bottomMargin: StudioDock.bottomMargin,
    fadeHeight: OffbeatFade.studioHeight,
    dock: _ConnectedDock(navigationShell: navigationShell),
  );
}

/// The dock on the playback providers ([DockPlaybackBuilder], the same
/// reading as Simple's): the track, playing or paused, the progress, and
/// "Now playing" for [trackTitleDuration] after a track change. The
/// transport and the swipes call the player controls; tapping the track
/// pushes Now Playing above the open tab (`<tab>/now-playing`; Back returns
/// to where the person was) and the sleeve grows into it
/// ([nowPlayingSleeveTag]).
class _ConnectedDock extends ConsumerWidget {
  const _ConnectedDock({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DockPlaybackBuilder(
    builder: (context, playback) {
      final currentTab = StudioDock.tabs[navigationShell.currentIndex];
      return StudioDock(
        currentTab: currentTab,
        onTabSelected: (tab) {
          final index = StudioDock.tabs.indexOf(tab);
          // The open tab again: back to its first screen.
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        track: playback.track,
        playing: playback.playing,
        progress: playback.progress,
        showTrackTitle: playback.showTrackTitle,
        onOpenPlayer: () => context.push(
          ShellScreens.nowPlaying.locationUnder(
            AppRoutes.tab(AppMode.studio, currentTab),
          ),
        ),
        onPlayPause: () => ref.read(playerControlsProvider).playPause(),
        onPrevious: () => ref.read(playerControlsProvider).skipToPrevious(),
        onNext: () => ref.read(playerControlsProvider).skipToNext(),
        sleeveHeroTag: nowPlayingSleeveTag,
      );
    },
  );
}
