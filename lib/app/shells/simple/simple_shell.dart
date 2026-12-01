import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audio_service/audio_service.dart' show MediaItem;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design/accent/accent_palette.dart';
import '../../../design/accent/animated_accent.dart';
import '../../../design/components/music/fade.dart';
import '../../../features/player/data/accent_providers.dart';
import '../../../features/player/data/playback_providers.dart';
import '../../../features/settings/domain/settings_values.dart';
import '../../placeholder_pages.dart';
import '../../routes/app_routes.dart';
import '../../routes/route_table.dart';
import 'simple_dock.dart';

/// The Simple mode shell (ADR-003): Home, Search and Library, each tab with
/// its own stack ([navigationShell]), under the fused dock ([SimpleDock]).
///
/// - The shell carries the playing track's accent ([AnimatedAccent] on
///   `accentPaletteProvider`, Brass when nothing plays), so the dock and
///   every screen in it show the colour of the song (`design-direction.md`
///   §2.2).
/// - It sets the status-bar icons for its theme: dark on Bone, light on Ink
///   (owner decision 2026-12-01), for every screen inside it that does not
///   set its own.
/// - Screens scroll under the dock and the 150 px fade ([OffbeatFade]).
class SimpleShell extends ConsumerWidget {
  const SimpleShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette =
        ref.watch(accentPaletteProvider).value ?? AccentPalette.fallback;
    return AnimatedAccent(
      palette: palette,
      child: Builder(
        builder: (context) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          // Raised above a system navigation bar taller than the artboard's
          // 22 px gap (three-button navigation); the fade grows with it.
          final bottom = math.max(
            SimpleDock.bottomMargin,
            MediaQuery.viewPaddingOf(context).bottom,
          );
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                children: [
                  Positioned.fill(child: navigationShell),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: OffbeatFade(
                      height:
                          OffbeatFade.simpleHeight +
                          bottom -
                          SimpleDock.bottomMargin,
                    ),
                  ),
                  Positioned(
                    left: SimpleDock.sideMargin,
                    right: SimpleDock.sideMargin,
                    bottom: bottom,
                    child: _ConnectedDock(navigationShell: navigationShell),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The dock on the playback providers (WI-025): the current track, playing
/// or paused, and how far it has played. When the track changes to another
/// one (not when a queue starts from nothing), the dock shows its title for
/// [trackTitleDuration], then the tabs again. Tapping the sleeve pushes Now
/// Playing above the open tab (`<tab>/now-playing`; Back returns to where
/// the person was) and the sleeve grows into it ([nowPlayingSleeveTag]).
class _ConnectedDock extends ConsumerStatefulWidget {
  const _ConnectedDock({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<_ConnectedDock> createState() => _ConnectedDockState();
}

/// How long the dock shows a new track's title ("for a moment",
/// `variant-a-acoustic.md`; the design gives no duration, WI-028 chose it).
const Duration trackTitleDuration = Duration(seconds: 3);

class _ConnectedDockState extends ConsumerState<_ConnectedDock> {
  Timer? _titleTimer;
  bool _showTitle = false;

  StatefulNavigationShell get _shell => widget.navigationShell;

  void _trackChanged(MediaItem? previous, MediaItem? next) {
    _titleTimer?.cancel();
    final changed = previous != null && next != null && previous != next;
    setState(() => _showTitle = changed);
    if (changed) {
      _titleTimer = Timer(trackTitleDuration, () {
        if (mounted) setState(() => _showTitle = false);
      });
    }
  }

  @override
  void dispose() {
    _titleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MediaItem?>(currentTrackProvider, _trackChanged);
    final item = ref.watch(currentTrackProvider);
    final playing = ref.watch(
      playbackStatusProvider.select((s) => s.showsPause),
    );
    // The position ticks only while something listens: only with a track.
    final progress = item == null
        ? 0.0
        : ref.watch(playbackPositionProvider.select((p) => p.fraction ?? 0.0));
    final artUri = item?.artUri;
    final currentTab = SimpleDock.tabs[_shell.currentIndex];
    return SimpleDock(
      currentTab: currentTab,
      onTabSelected: (tab) {
        final index = SimpleDock.tabs.indexOf(tab);
        // The open tab again: back to its first screen.
        _shell.goBranch(index, initialLocation: index == _shell.currentIndex);
      },
      track: item == null
          ? null
          : DockTrack(
              title: item.title,
              artist: item.artist ?? '',
              artwork: artUri != null && artUri.scheme == 'file'
                  ? FileImage(File.fromUri(artUri))
                  : null,
            ),
      playing: playing,
      progress: progress,
      showTrackTitle: _showTitle,
      onOpenPlayer: () => context.push(
        ShellScreens.nowPlaying.locationUnder(
          AppRoutes.tab(AppMode.simple, currentTab),
        ),
      ),
      onPlayPause: () => ref.read(playerControlsProvider).playPause(),
      sleeveHeroTag: nowPlayingSleeveTag,
    );
  }
}
