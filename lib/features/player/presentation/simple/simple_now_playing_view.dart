import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/sleep_timer_providers.dart';
import '../../domain/sleep_timer_state.dart';
import '../shared/now_playing_controller.dart';
import '../shared/now_playing_page.dart';
import '../shared/now_playing_parts.dart';
import '../shared/sleep_timer_sheet.dart';
import '../../../library/presentation/shared/display_names.dart';

/// Simple's Now Playing (`A-S30-NowPlaying`): the shared skeleton with the
/// 310 px sleeve and the plain seek bar, and one "Up next" line under the
/// transport that opens Up Next and Lyrics (S-32 / S-33, WI-037).
class SimpleNowPlayingView extends ConsumerWidget {
  const SimpleNowPlayingView({
    super.key,
    required this.track,
    required this.navigation,
  });

  final NowPlayingTrack track;
  final NowPlayingNavigation navigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(nowPlayingNextProvider);
    final sleeping = switch (ref.watch(sleepTimerStateProvider).value) {
      null || SleepTimerOff() => false,
      _ => true,
    };
    return NowPlayingSkeleton(
      metrics: NowPlayingMetrics.simple,
      track: track,
      seek: const NowPlayingSeek(),
      onClose: navigation.close,
      onSwipeUp: navigation.openUpNext,
      onOpenSource: navigation.openSource,
      onOpenArtist: navigation.openArtist,
      onMoreOptions: navigation.moreOptions,
      below: next == null && !sleeping
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                OffbeatSpacing.s24,
                OffbeatSpacing.screenMargin,
                OffbeatSpacing.s24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (next != null)
                    SimpleUpNextLine(
                      next: next,
                      onPressed: navigation.openUpNext,
                    ),
                  if (next != null && sleeping)
                    const SizedBox(height: OffbeatSpacing.s8),
                  // WI-038: the sleep timer's time left, while one runs.
                  if (sleeping)
                    Center(
                      child: SleepTimerNote(
                        onPressed: navigation.openSleepTimer,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// The "Up next" line (`A-S30`): a 56 px `surface-1` panel with 20 px
/// corners, the next song's 40 px sleeve, "Up next" over its title and
/// artist, and a chevron up. One button: "Show up next and lyrics".
/// Hidden when nothing plays next.
class SimpleUpNextLine extends StatelessWidget {
  const SimpleUpNextLine({super.key, required this.next, this.onPressed});

  final NowPlayingTrack next;
  final VoidCallback? onPressed;

  static const double height = 56;
  static const double sleeveSize = 40;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final line = l10n.nowPlayingUpNextTrack(
      next.title,
      displayArtist(next.artist, l10n),
    );
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: l10n.nowPlayingShowUpNext,
      semanticHint: line,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatRadii.panel,
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(minHeight: height),
          padding: const EdgeInsetsDirectional.fromSTEB(
            OffbeatSpacing.s8,
            OffbeatSpacing.s8,
            14,
            OffbeatSpacing.s8,
          ),
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? colors.pressedSurface
                : t.surface1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(OffbeatRadii.panel),
            ),
          ),
          child: Row(
            children: [
              OffbeatArtwork(image: next.image, size: sleeveSize),
              const SizedBox(width: OffbeatSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.nowPlayingUpNext,
                      style: OffbeatType.micro.copyWith(color: t.text2),
                    ),
                    Text(
                      line,
                      style: OffbeatType.label.copyWith(color: t.text1),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OffbeatSpacing.s12),
              OffbeatIcon(OffbeatIcons.chevronUp, size: 20, color: t.text2),
            ],
          ),
        ),
      ),
    );
  }
}
