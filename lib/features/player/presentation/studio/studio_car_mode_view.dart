import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/track_time.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/now_playing_controller.dart';
import '../../../library/presentation/shared/display_names.dart';

// B-S40-CarMode (WI-044), Studio only: "Car mode" and Leave, the title
// very large over the artist, the progress, a very large transport
// (previous 96, play / pause 136, next 96), Like and Up next. No "Say a song
// or artist": voice search is hidden (ADR-008). The accent only on the
// play button, the progress's played part and the liked heart (§2.2).

/// What Car mode shows.
@immutable
final class CarModeValues {
  const CarModeValues({
    required this.track,
    required this.next,
    required this.playing,
    required this.liked,
    required this.position,
    this.castingTo,
  });

  /// The current track; null when nothing is queued.
  final NowPlayingTrack? track;

  /// The track that plays next, or null.
  final NowPlayingTrack? next;
  final bool playing;
  final bool liked;
  final Duration position;

  /// The Cast device's name while casting (WI-063); null on the phone.
  final String? castingTo;
}

/// What Car mode's controls do.
@immutable
final class CarModeActions {
  const CarModeActions({
    required this.onLeave,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onLike,
    required this.onUpNext,
  });

  final VoidCallback onLeave;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// Null when the track cannot be liked (not a library track).
  final VoidCallback? onLike;
  final VoidCallback onUpNext;
}

/// The design's sizes (`B-S40`).
abstract final class CarModeMetrics {
  static const double leaveSize = 56;
  static const double leaveGlyph = 28;
  static const double skipSize = 96;
  static const double skipRadius = 28;
  static const double skipGlyph = 40;
  static const double playSize = 136;
  static const double playGlyph = 56;

  /// The paused play button's corners: Now Playing's 24 on 76, scaled.
  static const double playPausedRadius = 44;

  /// The transport's least gap between buttons; below it the three shrink
  /// together (a 360 px phone), never under 48 px.
  static const double transportGap = 8;
  static const double progressHeight = 10;
  static const double tileHeight = 92;
  static const double likeWidth = 112;
  static const double tilePadding = 18;
  static const double tileGlyph = 24;
}

/// The screen under the status bar: scrolls when large text makes it taller
/// than the phone, else the transport and tiles sit at the bottom.
class StudioCarModeView extends StatelessWidget {
  const StudioCarModeView({
    super.key,
    required this.values,
    required this.actions,
  });

  final CarModeValues values;
  final CarModeActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = values.track;
    final bottom = math.max(
      OffbeatSpacing.screenMargin,
      MediaQuery.viewPaddingOf(context).bottom,
    );
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                0,
                OffbeatSpacing.screenMargin,
                bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CarModeHeader(
                    onLeave: actions.onLeave,
                    castingTo: values.castingTo,
                  ),
                  if (track == null)
                    OffbeatEmptyState(
                      title: l10n.nowPlayingNothingPlaying,
                      body: l10n.nowPlayingNothingPlayingBody,
                    )
                  else ...[
                    CarModeTitle(track: track),
                    const SizedBox(height: 28),
                    CarModeProgress(
                      position: values.position,
                      duration: track.duration,
                    ),
                    const Spacer(),
                    const SizedBox(height: 28),
                    CarModeTransport(
                      width:
                          constraints.maxWidth -
                          OffbeatSpacing.screenMargin * 2,
                      playing: values.playing,
                      onPlayPause: actions.onPlayPause,
                      onPrevious: actions.onPrevious,
                      onNext: actions.onNext,
                    ),
                    const SizedBox(height: 28),
                    CarModeTiles(
                      liked: values.liked,
                      next: values.next,
                      onLike: actions.onLike,
                      onUpNext: actions.onUpNext,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Car mode" (`label`, `text-2`; "Car mode · On Living room TV" while
/// casting, WI-063) and Leave (a 56 px x, 28 px glyph), the button reaching
/// 12 px into the right margin as the artboard's does.
class CarModeHeader extends StatelessWidget {
  const CarModeHeader({super.key, required this.onLeave, this.castingTo});

  final VoidCallback onLeave;

  /// The Cast device's name while casting.
  final String? castingTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              castingTo == null
                  ? l10n.carModeTitle
                  : l10n.carModeCastingTo(castingTo!),
              style: OffbeatType.label.copyWith(color: c.text2),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(OffbeatSpacing.s12, 0),
          child: OffbeatIconButton(
            icon: OffbeatIcons.x,
            semanticLabel: l10n.carModeLeave,
            size: CarModeMetrics.leaveSize,
            iconSize: CarModeMetrics.leaveGlyph,
            onPressed: onLeave,
          ),
        ),
      ],
    );
  }
}

/// The title (`display-xl`, `text-1`) over the artist (`title` at 500,
/// `text-2`), 8 apart, 20 under the header; both wrap.
class CarModeTitle extends StatelessWidget {
  const CarModeTitle({super.key, required this.track});

  final NowPlayingTrack track;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: const EdgeInsets.only(top: OffbeatSpacing.screenMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            track.title,
            style: OffbeatType.displayXl.copyWith(color: c.text1),
          ),
          const SizedBox(height: OffbeatSpacing.s8),
          Text(
            displayArtist(track.artist, AppLocalizations.of(context)),
            style: OffbeatType.title.copyWith(
              color: c.text2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// How far the track has played: a 10 px `surface-3` pill, the played part
/// in the accent (the seek bar's played part, §2.2). Not a control (no
/// seeking while driving); read as "1:24 of 3:42".
class CarModeProgress extends StatelessWidget {
  const CarModeProgress({
    super.key,
    required this.position,
    required this.duration,
  });

  final Duration position;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final total = duration.inMilliseconds;
    final fraction = total <= 0
        ? 0.0
        : (position.inMilliseconds / total).clamp(0.0, 1.0);
    return Semantics(
      label: l10n.seekLabel,
      value: l10n.seekValue(
        formatTrackTime(position > duration ? duration : position),
        formatTrackTime(duration),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CarModeMetrics.progressHeight / 2),
        child: SizedBox(
          height: CarModeMetrics.progressHeight,
          child: ColoredBox(
            color: colors.tokens.surface3,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fraction,
              child: ColoredBox(color: colors.accent),
            ),
          ),
        ),
      ),
    );
  }
}

/// Previous (96), play / pause (136, the primary fill, round while
/// playing), next (96), spread over the row; when [width] (the row's) is
/// too narrow for the three with [CarModeMetrics.transportGap] between
/// them, all three shrink in step. [width] is given rather than measured:
/// the screen sizes this row by its intrinsic height.
class CarModeTransport extends StatelessWidget {
  const CarModeTransport({
    super.key,
    required this.width,
    required this.playing,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
  });

  final double width;
  final bool playing;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// How much the buttons shrink to fit [width] (1: not at all).
  static double scaleFor(double width) {
    const needed =
        CarModeMetrics.skipSize * 2 +
        CarModeMetrics.playSize +
        CarModeMetrics.transportGap * 2;
    return math.min(1.0, width / needed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scale = scaleFor(width);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        CarModeSkipButton(
          icon: OffbeatIcons.skipBack,
          semanticLabel: l10n.controlPreviousTrack,
          scale: scale,
          onPressed: onPrevious,
        ),
        OffbeatPlayPauseButton(
          playing: playing,
          onPressed: onPlayPause,
          playLabel: l10n.controlPlay,
          pauseLabel: l10n.controlPause,
          diameter: CarModeMetrics.playSize * scale,
          glyphSize: CarModeMetrics.playGlyph * scale,
          squaredRadius: CarModeMetrics.playPausedRadius * scale,
        ),
        CarModeSkipButton(
          icon: OffbeatIcons.skipForward,
          semanticLabel: l10n.controlNextTrack,
          scale: scale,
          onPressed: onNext,
        ),
      ],
    );
  }
}

/// A 96 px skip button: a `surface-1` rounded square (28 px corners,
/// `surface-2` while pressed) with a filled 40 px glyph in `text-1`; a
/// light tap on press.
class CarModeSkipButton extends StatelessWidget {
  const CarModeSkipButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.scale = 1,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final size = CarModeMetrics.skipSize * scale;
    final radius = CarModeMetrics.skipRadius * scale;
    return OffbeatPressable(
      onPressed: () {
        HapticFeedback.lightImpact();
        onPressed();
      },
      semanticLabel: semanticLabel,
      excludeChildSemantics: true,
      builder: (context, states) => Center(
        child: FocusRing(
          visible: states.contains(WidgetState.focused),
          radius: radius,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: states.contains(WidgetState.pressed)
                  ? c.surface2
                  : c.surface1,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: OffbeatIcon(
              icon,
              size: CarModeMetrics.skipGlyph * scale,
              color: c.text1,
              filled: true,
            ),
          ),
        ),
      ),
    );
  }
}

/// Like (112 wide) and Up next (the rest, with the next song's title under
/// it), 10 apart: 92 px `surface-1` tiles with 20 px corners, growing with
/// large text.
class CarModeTiles extends StatelessWidget {
  const CarModeTiles({
    super.key,
    required this.liked,
    required this.next,
    required this.onLike,
    required this.onUpNext,
  });

  final bool liked;
  final NowPlayingTrack? next;
  final VoidCallback? onLike;
  final VoidCallback onUpNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final c = colors.tokens;
    final onLike = this.onLike;
    final nextTitle = next?.title ?? l10n.upNextNothingNext;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: CarModeMetrics.likeWidth,
            child: CarModeTile(
              icon: OffbeatIcon(
                OffbeatIcons.heart,
                size: CarModeMetrics.tileGlyph,
                color: liked ? colors.accent : c.text1,
                filled: liked,
              ),
              label: l10n.nowPlayingLike,
              semanticLabel: l10n.nowPlayingLike,
              toggled: liked,
              onPressed: onLike == null
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      onLike();
                    },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: CarModeTile(
              icon: OffbeatIcon(
                OffbeatIcons.listMusic,
                size: CarModeMetrics.tileGlyph,
                color: c.text1,
              ),
              label: l10n.nowPlayingUpNext,
              subtitle: nextTitle,
              semanticLabel: next == null
                  ? '${l10n.nowPlayingUpNext}. $nextTitle'
                  : l10n.carModeUpNextLabel(nextTitle),
              isLink: true,
              onPressed: onUpNext,
            ),
          ),
        ],
      ),
    );
  }
}

/// One tile: [icon] and [label] (`title`, `text-1`, 10 apart) over an
/// optional [subtitle] (`body`, `text-2`, one line), 18 px side padding.
class CarModeTile extends StatelessWidget {
  const CarModeTile({
    super.key,
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.subtitle,
    this.toggled,
    this.isLink = false,
  });

  final Widget icon;
  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final String? subtitle;
  final bool? toggled;
  final bool isLink;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final subtitle = this.subtitle;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      toggled: toggled,
      isLink: isLink,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatRadii.panel,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: CarModeMetrics.tileHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: CarModeMetrics.tilePadding,
            vertical: OffbeatSpacing.s12,
          ),
          decoration: BoxDecoration(
            color: states.contains(WidgetState.pressed)
                ? c.surface2
                : c.surface1,
            borderRadius: BorderRadius.circular(OffbeatRadii.panel),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  icon,
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      style: OffbeatType.title.copyWith(color: c.text1),
                    ),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: OffbeatSpacing.s4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.body.copyWith(color: c.text2),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
