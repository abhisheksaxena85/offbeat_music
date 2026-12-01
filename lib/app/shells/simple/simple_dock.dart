import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design/components/controls/control_colors.dart';
import '../../../design/components/controls/pressable.dart';
import '../../../design/components/music/disc.dart';
import '../../../design/components/music/frosted_surface.dart';
import '../../../design/icons/offbeat_icon.dart';
import '../../../design/icons/offbeat_icons.dart';
import '../../../design/tokens/elevation.dart';
import '../../../design/tokens/motion.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../features/settings/domain/settings_values.dart';
import '../../../l10n/app_localizations.dart';
import '../../routes/route_table.dart';

/// The track the dock's player part shows.
@immutable
final class DockTrack {
  const DockTrack({required this.title, required this.artist, this.artwork});

  final String title;
  final String artist;

  /// The sleeve; null shows the placeholder disc.
  final ImageProvider? artwork;
}

/// Simple mode's fused dock (`kit.js` `K.dockA`, artboard `A-S31-Dock`,
/// signature element 1): one floating, translucent bar with the three tabs
/// on the left and, while a queue exists, the spinning sleeve in its
/// progress ring and the play / pause button on the right.
///
/// Its states (S-31 A):
///
/// - **Playing**: the sleeve turns, the ring fills, the button is round and
///   shows pause.
/// - **Paused**: the sleeve stops, the button squares off (14 px corners)
///   and shows play; the shape morphs over `motion-standard`
///   (`design-direction.md` §6, move 3).
/// - **Track changed** ([showTrackTitle]): the tabs give way to the open
///   tab's icon and "Now playing" over the new title, until the shell
///   brings the tabs back.
/// - **Nothing queued** ([track] null): the tabs only, in a bar centred and
///   as wide as the tabs need with the longest label open, so it keeps its
///   width when the tab changes (226 px at 390 px in the artboard).
///
/// The open tab is a pill with its icon and label in the accent on the
/// accent at 16 % (dark) or 12 % (light); the others are 48 px icon circles
/// in `text-2`. When the label does not fit (a narrow screen, a large text
/// scale), the open tab shows its icon only, as the dock's compact tab does;
/// its name is still read. A tab change ticks (selection haptic); play /
/// pause gives a light tap (§6, "Haptics"). With reduce motion nothing moves:
/// changes are 120 ms fades.
///
/// The bar is `surface-2` at 78 % over a 24 px blur
/// ([OffbeatFrostedSurface]), solid with reduce transparency; a 1 px `line`
/// edge, and the soft shadow in the light theme (§4).
///
/// Only draws: the shell ([SimpleShell]) gives it the playback state and the
/// callbacks, and places it.
class SimpleDock extends StatelessWidget {
  const SimpleDock({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
    this.track,
    this.playing = false,
    this.progress = 0,
    this.showTrackTitle = false,
    this.onOpenPlayer,
    this.onPlayPause,
    this.sleeveHeroTag,
  });

  final ShellTab currentTab;

  /// A tab was tapped (the open one too: the shell takes it to its first
  /// screen).
  final ValueChanged<ShellTab> onTabSelected;

  /// The current track; null when nothing is queued (navigation only).
  final DockTrack? track;

  /// Whether music plays: the sleeve turns and the button shows pause.
  final bool playing;

  /// Share of the current track played, 0–1 (the ring).
  final double progress;

  /// Shows "Now playing" and the title in place of the tabs (the track just
  /// changed). Ignored when nothing is queued.
  final bool showTrackTitle;

  final VoidCallback? onOpenPlayer;
  final VoidCallback? onPlayPause;

  /// Makes the sleeve a [Hero] with this tag, so it grows into Now
  /// Playing's large sleeve (§6, move 2); null for none.
  final Object? sleeveHeroTag;

  /// The tabs, in bar order.
  static final List<ShellTab> tabs = ShellTab.of(AppMode.simple);

  /// Height of the bar inside its 1 px edge.
  static const double barHeight = 64;

  /// Width of the bar's edge.
  static const double edgeWidth = 1;

  /// Gap between the screen's sides and the dock.
  static const double sideMargin = OffbeatSpacing.s16;

  /// Gap between the bottom of the screen and the dock (`kit.js`: 22); the
  /// shell raises it above a taller system navigation bar.
  static const double bottomMargin = 22;

  /// Space between the bar's edge and its first and last item.
  static const double padding = OffbeatSpacing.s8;

  /// Space between items.
  static const double gap = OffbeatSpacing.s4;

  /// Edge of a tab target and of the open tab's pill.
  static const double tabSize = 48;

  /// Tab icon size.
  static const double tabIconSize = 22;

  /// Open tab pill: padding before the icon, between icon and label, after
  /// the label (`kit.js`: `0 16px 0 14px`, gap 8).
  static const double pillPaddingStart = 14;
  static const double pillGap = OffbeatSpacing.s8;
  static const double pillPaddingEnd = OffbeatSpacing.s16;

  /// Side padding of the "Now playing" title (`kit.js`: `0 8px`).
  static const double titlePadding = OffbeatSpacing.s8;

  /// Opacity of the accent behind the open tab (`kit.js` `soft`).
  static const double softAccentOpacityDark = 0.16;
  static const double softAccentOpacityLight = 0.12;

  /// Drawn size of the play / pause button, its icon, and its corner radius
  /// when paused (`kit.js`: 44, 20, 14); round while playing.
  static const double playButtonSize = 44;
  static const double playIconSize = 20;
  static const double pausedButtonRadius = 14;

  /// The play button's target is 48 wide with its 44 px circle centred, so
  /// it takes this much of the gap before it and of the padding after it:
  /// the circle stays where the artboard draws it.
  static const double _overhang = (tabSize - playButtonSize) / 2;

  /// The open tab's background: the accent at [softAccentOpacityDark] or
  /// [softAccentOpacityLight].
  static Color softAccentOf(BuildContext context) {
    final colors = ControlColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return colors.accent.withValues(
      alpha: dark ? softAccentOpacityDark : softAccentOpacityLight,
    );
  }

  /// How long changes take: [OffbeatMotion.standard], or nothing with reduce
  /// motion (fades then take [OffbeatMotion.micro]).
  static Duration _moveDuration(BuildContext context) =>
      _reduceMotion(context) ? Duration.zero : OffbeatMotion.standard;

  static Duration _fadeDuration(BuildContext context) =>
      _reduceMotion(context) ? OffbeatMotion.micro : OffbeatMotion.standard;

  static bool _reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = ControlColors.of(context).tokens;
    final l10n = AppLocalizations.of(context);
    final track = this.track;
    final queued = track != null;
    final shape = StadiumBorder(
      side: BorderSide(color: t.line, width: edgeWidth),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth - edgeWidth * 2;
        final endPadding = queued ? padding - _overhang : padding;
        // What the row needs besides the open tab's label (with the
        // artboard's two gaps around the space before the sleeve).
        final fixed =
            padding +
            endPadding +
            (tabs.length - 1) * (tabSize + gap) +
            pillPaddingStart +
            tabIconSize +
            pillGap +
            pillPaddingEnd +
            (queued
                ? gap * 2 + OffbeatDisc.defaultSize + gap - _overhang + tabSize
                : 0);
        final labelWidths = {
          for (final tab in tabs) tab: _textWidth(context, _labelOf(l10n, tab)),
        };
        final showLabel = labelWidths[currentTab]! <= room - fixed;
        final widest = labelWidths.values.reduce((a, b) => a > b ? a : b);
        // Nothing queued: as wide as the longest label needs, centred.
        final width = !queued && fixed + widest <= room ? fixed + widest : room;

        final tabRow = Row(
          key: const ValueKey('tabs'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, tab) in tabs.indexed) ...[
              if (i > 0) const SizedBox(width: gap),
              _DockTab(
                tab: tab,
                label: _labelOf(l10n, tab),
                open: tab == currentTab,
                showLabel: showLabel,
                onPressed: () => _selectTab(tab),
              ),
            ],
          ],
        );

        final Widget row;
        if (track == null) {
          row = Center(child: tabRow);
        } else {
          final Widget left = showTrackTitle
              ? Row(
                  key: const ValueKey('title'),
                  children: [
                    _DockTab(
                      tab: currentTab,
                      label: _labelOf(l10n, currentTab),
                      open: true,
                      showLabel: false,
                      onPressed: () => _selectTab(currentTab),
                    ),
                    const SizedBox(width: gap),
                    Expanded(child: _TrackTitle(title: track.title)),
                  ],
                )
              : tabRow;
          row = Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: _fadeDuration(context),
                  switchInCurve: OffbeatMotion.curve,
                  switchOutCurve: OffbeatMotion.curve,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [...previous, ?current],
                  ),
                  child: left,
                ),
              ),
              const SizedBox(width: gap * 2),
              OffbeatDisc(
                artwork: track.artwork,
                progress: progress,
                playing: playing,
                title: track.title,
                artist: track.artist,
                onTap: onOpenPlayer,
                heroTag: sleeveHeroTag,
              ),
              const SizedBox(width: gap - _overhang),
              _PlayPauseButton(
                playing: playing,
                onPressed: onPlayPause == null
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        onPlayPause!();
                      },
              ),
            ],
          );
        }

        return Align(
          heightFactor: 1,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: l10n.dockLabel,
            child: CustomPaint(
              painter: _OutsideShadowPainter(
                shadows: OffbeatElevation.floatingShadow(theme.brightness),
              ),
              foregroundPainter: _EdgePainter(shape),
              child: ClipPath.shape(
                shape: shape,
                child: OffbeatFrostedSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(edgeWidth),
                    child: SizedBox(
                      width: width,
                      height: barHeight,
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: padding,
                          end: endPadding,
                        ),
                        child: row,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _selectTab(ShellTab tab) {
    if (tab != currentTab) HapticFeedback.selectionClick();
    onTabSelected(tab);
  }

  static String _labelOf(AppLocalizations l10n, ShellTab tab) => switch (tab) {
    ShellTab.home => l10n.tabHome,
    ShellTab.search => l10n.tabSearch,
    ShellTab.library => l10n.tabLibrary,
    // Not in Simple's dock ([tabs]).
    ShellTab.studio || ShellTab.you => tab.name,
  };

  static double _textWidth(BuildContext context, String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: OffbeatType.label),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

IconData _iconOf(ShellTab tab) => switch (tab) {
  ShellTab.home => OffbeatIcons.house,
  ShellTab.search => OffbeatIcons.search,
  ShellTab.library => OffbeatIcons.library,
  ShellTab.studio || ShellTab.you => OffbeatIcons.house,
};

/// "Now playing" over the new title (`kit.js`: micro in `text-2`, label in
/// `text-1`, one line each, the title cut with an ellipsis as drawn). A live
/// region, so screen readers announce the change.
class _TrackTitle extends StatelessWidget {
  const _TrackTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SimpleDock.titlePadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.dockNowPlaying,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OffbeatType.micro.copyWith(color: t.text2),
            ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OffbeatType.label.copyWith(color: t.text1),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tab: the open one is a pill (icon and label, or icon only when
/// [showLabel] is false) on the soft accent; the others are icon circles.
/// The pill grows and the colours change over `motion-standard` (§6, "tab
/// changes"); with reduce motion the colours fade in 120 ms and nothing
/// grows.
class _DockTab extends StatelessWidget {
  const _DockTab({
    required this.tab,
    required this.label,
    required this.open,
    required this.showLabel,
    required this.onPressed,
  });

  final ShellTab tab;
  final String label;
  final bool open;
  final bool showLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final withLabel = open && showLabel;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: label,
      selected: open,
      excludeChildSemantics: true,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final content = open ? colors.accent : t.text2;
        final soft = SimpleDock.softAccentOf(context);
        final Color background = open
            ? (pressed ? ControlColors.pressedFill(soft, content) : soft)
            : (pressed ? colors.pressedSurface : soft.withValues(alpha: 0));
        final icon = OffbeatIcon(
          _iconOf(tab),
          size: SimpleDock.tabIconSize,
          color: content,
        );
        return FocusRing(
          visible: states.contains(WidgetState.focused),
          child: AnimatedContainer(
            duration: pressed
                ? OffbeatMotion.micro
                : SimpleDock._fadeDuration(context),
            curve: OffbeatMotion.curve,
            height: SimpleDock.tabSize,
            constraints: const BoxConstraints(minWidth: SimpleDock.tabSize),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: background,
              shape: const StadiumBorder(),
            ),
            child: _GrowOrNot(
              child: withLabel
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: SimpleDock.pillPaddingStart,
                        end: SimpleDock.pillPaddingEnd,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          icon,
                          const SizedBox(width: SimpleDock.pillGap),
                          Text(
                            label,
                            maxLines: 1,
                            softWrap: false,
                            style: OffbeatType.label.copyWith(color: content),
                          ),
                        ],
                      ),
                    )
                  : icon,
            ),
          ),
        );
      },
    );
  }
}

/// [child] growing and shrinking over `motion-standard` ([AnimatedSize]),
/// or at once with reduce motion: a zero-length [AnimatedSize] would finish
/// inside its own layout, which Flutter does not allow.
class _GrowOrNot extends StatelessWidget {
  const _GrowOrNot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SimpleDock._reduceMotion(context)
      ? child
      : AnimatedSize(
          duration: OffbeatMotion.standard,
          curve: OffbeatMotion.curve,
          child: child,
        );
}

/// The primary play / pause button (`kit.js`: 44 px, the primary fill,
/// filled 20 px glyph): round while playing, a rounded square when paused,
/// the shape morphing over `motion-standard` (§6, move 3; the generator's
/// `border-radius .22s`). With reduce motion the shape changes at once and
/// the glyph fades in 120 ms. Read as "Pause" / "Play". The target is
/// 48 × 48.
class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.playing, required this.onPressed});

  final bool playing;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final l10n = AppLocalizations.of(context);
    final radius = playing
        ? SimpleDock.playButtonSize / 2
        : SimpleDock.pausedButtonRadius;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: playing ? l10n.controlPause : l10n.controlPlay,
      excludeChildSemantics: true,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        return Center(
          widthFactor: 1,
          heightFactor: 1,
          child: FocusRing(
            visible: states.contains(WidgetState.focused),
            radius: radius,
            child: AnimatedContainer(
              duration: SimpleDock._moveDuration(context),
              curve: OffbeatMotion.curve,
              width: SimpleDock.playButtonSize,
              height: SimpleDock.playButtonSize,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: pressed
                    ? ControlColors.pressedFill(
                        colors.primaryFill,
                        colors.onPrimaryFill,
                      )
                    : colors.primaryFill,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
              child: AnimatedSwitcher(
                duration: OffbeatMotion.micro,
                child: OffbeatIcon(
                  playing ? OffbeatIcons.pause : OffbeatIcons.play,
                  key: ValueKey(playing),
                  size: SimpleDock.playIconSize,
                  color: colors.onPrimaryFill,
                  filled: true,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Paints [shadows] outside the dock only, as CSS `box-shadow` does: under
/// a translucent bar a full shadow would show through and darken it.
class _OutsideShadowPainter extends CustomPainter {
  _OutsideShadowPainter({required this.shadows});

  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty) return;
    final rect = Offset.zero & size;
    final outline = const StadiumBorder().getOuterPath(rect);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(size.longestSide))
      ..addPath(outline, Offset.zero);
    canvas
      ..save()
      ..clipPath(outside);
    for (final shadow in shadows) {
      canvas.drawPath(
        const StadiumBorder().getOuterPath(
          rect.shift(shadow.offset).inflate(shadow.spreadRadius),
        ),
        shadow.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OutsideShadowPainter old) => old.shadows != shadows;
}

/// The dock's 1 px edge, drawn over the blurred bar.
class _EdgePainter extends CustomPainter {
  _EdgePainter(this.shape);

  final StadiumBorder shape;

  @override
  void paint(Canvas canvas, Size size) =>
      shape.paint(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(_EdgePainter old) => old.shape != shape;
}
