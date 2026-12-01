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
import 'simple_dock.dart';

/// The Simple mode shell (ADR-003): Home, Search and Library, each tab with
/// its own stack ([navigationShell]), under the fused dock ([SimpleDock]).
///
/// [DockedShellFrame] carries the playing track's accent, sets the
/// status-bar icons per theme, and places the dock 16 px from the sides and
/// 22 px from the bottom over the 150 px fade ([OffbeatFade]).
class SimpleShell extends StatelessWidget {
  const SimpleShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => DockedShellFrame(
    body: navigationShell,
    sideMargin: SimpleDock.sideMargin,
    bottomMargin: SimpleDock.bottomMargin,
    fadeHeight: OffbeatFade.simpleHeight,
    dock: _ConnectedDock(navigationShell: navigationShell),
  );
}

/// The dock on the playback providers ([DockPlaybackBuilder]). When the
/// track changes to another one, the dock shows its title for
/// [trackTitleDuration], then the tabs again. Tapping the sleeve pushes Now
/// Playing above the open tab (`<tab>/now-playing`; Back returns to where
/// the person was) and the sleeve grows into it ([nowPlayingSleeveTag]).
class _ConnectedDock extends ConsumerWidget {
  const _ConnectedDock({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DockPlaybackBuilder(
    builder: (context, playback) {
      final currentTab = SimpleDock.tabs[navigationShell.currentIndex];
      return SimpleDock(
        currentTab: currentTab,
        onTabSelected: (tab) {
          final index = SimpleDock.tabs.indexOf(tab);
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
            AppRoutes.tab(AppMode.simple, currentTab),
          ),
        ),
        onPlayPause: () => ref.read(playerControlsProvider).playPause(),
        sleeveHeroTag: nowPlayingSleeveTag,
      );
    },
  );
}
