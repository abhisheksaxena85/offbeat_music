import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design/accent/accent_palette.dart';
import '../../../design/accent/animated_accent.dart';
import '../../../design/components/music/fade.dart';
import '../../../features/player/data/accent_providers.dart';
import '../../../features/player/presentation/shared/playback_notice_slot.dart';

/// What both shells put around their tabs (ADR-003): the tab navigators,
/// the fade the screens scroll under ([OffbeatFade]) and the floating dock.
///
/// - Carries the playing track's accent ([AnimatedAccent] on
///   `accentPaletteProvider`, Brass when nothing plays), so the dock and
///   every screen in it show the colour of the song (`design-direction.md`
///   §2.2).
/// - Sets the status-bar icons for its theme: dark on Bone, light on Ink
///   (owner decision 2026-12-01), for every screen inside it that does not
///   set its own.
/// - Shows the message about songs the player skipped or could not play
///   just above the dock (WI-052, [PlaybackNoticeSlot]).
/// - The dock sits [sideMargin] from the sides and [bottomMargin] from the
///   bottom, raised above a taller system navigation bar (three-button
///   navigation); the fade grows with it.
class DockedShellFrame extends ConsumerWidget {
  const DockedShellFrame({
    super.key,
    required this.body,
    required this.dock,
    required this.sideMargin,
    required this.bottomMargin,
    required this.fadeHeight,
  });

  /// The tabs (the shell's navigation shell).
  final Widget body;
  final Widget dock;
  final double sideMargin;
  final double bottomMargin;

  /// The fade's height when the dock sits at [bottomMargin].
  final double fadeHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette =
        ref.watch(accentPaletteProvider).value ?? AccentPalette.fallback;
    return AnimatedAccent(
      palette: palette,
      child: Builder(
        builder: (context) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          final bottom = math.max(
            bottomMargin,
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
                  Positioned.fill(child: body),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: OffbeatFade(
                      height: fadeHeight + bottom - bottomMargin,
                    ),
                  ),
                  Positioned(
                    left: sideMargin,
                    right: sideMargin,
                    bottom: bottom,
                    // WI-052: songs skipped or not playable are told just
                    // above the dock.
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [const PlaybackNoticeSlot(), dock],
                    ),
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
