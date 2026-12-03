import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design/components/controls/buttons.dart';
import '../../../design/components/controls/control_colors.dart';
import '../../../design/components/controls/pressable.dart';
import '../../../design/components/music/artwork.dart';
import '../../../design/components/music/dock_parts.dart';
import '../../../design/icons/offbeat_icon.dart';
import '../../../design/icons/offbeat_icons.dart';
import '../../../design/tokens/motion.dart';
import '../../../design/tokens/radii.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../features/settings/domain/settings_values.dart';
import '../../../l10n/app_localizations.dart';
import '../../routes/route_table.dart';
import '../shared/dock_playback.dart';
import '../shared/shell_tabs.dart';

/// Studio mode's dock (`kit.js` `K.dockB`, artboard `B-S31-Dock`): the
/// mini-player row above a five-tab bar, in one floating, translucent panel
/// ([OffbeatDockSurface], 28 px corners).
///
/// The mini-player (while a queue exists): the sleeve, title and artist
/// (one link to Now Playing), previous, play / pause and next, and a 2 px
/// progress line in the accent under the row. Its states (S-31 B):
///
/// - **Playing**: the button is round and shows pause.
/// - **Paused**: the button squares off (14 px corners) and shows play; the
///   shape morphs over `motion-standard` ([OffbeatPlayPauseButton], shared
///   with Simple's dock).
/// - **Track changed** ([showTrackTitle]): the sleeve, title and artist
///   cross-fade to the new track, and the line under the title reads "Now
///   playing" in place of the artist until the shell clears it (owner
///   decision 2026-12-01; the artboard draws no such state).
/// - **Casting** (WI-063): the line under the title reads "Artist · On
///   Living room TV".
/// - **Nothing queued** ([track] null): the tab bar only.
///
/// The tabs share the bar's width; each is an icon in a 52 × 28 pill over
/// its name. The open tab's pill is the accent at 16 % (dark) or 12 %
/// (light), its icon and name in the accent; the others in `text-2`. A tab
/// change ticks (selection haptic); play / pause gives a light tap. With
/// reduce motion nothing moves: changes are 120 ms fades.
///
/// Gestures: tapping the track opens Now Playing, the sleeve growing into
/// its large sleeve ([sleeveHeroTag], `design-direction.md` §6 move 2);
/// swiping the mini-player toward the start (left) plays the next track,
/// toward the end (right) the previous one. The track follows the finger
/// and goes back when let go; with reduce motion it stays put and only the
/// swipe counts.
///
/// All 44 px buttons of the artboard have 48 × 48 targets (owner decision
/// 2026-11-30); the gaps around them shrink by the difference, so every
/// circle stays where the artboard draws it.
///
/// Only draws: the shell ([StudioShell]) gives it the playback state and
/// the callbacks, and places it.
class StudioDock extends StatelessWidget {
  const StudioDock({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
    this.track,
    this.playing = false,
    this.progress = 0,
    this.showTrackTitle = false,
    this.onOpenPlayer,
    this.onPlayPause,
    this.onPrevious,
    this.onNext,
    this.sleeveHeroTag,
  });

  final ShellTab currentTab;

  /// A tab was tapped (the open one too: the shell takes it to its first
  /// screen).
  final ValueChanged<ShellTab> onTabSelected;

  /// The current track; null when nothing is queued (navigation only).
  final DockTrack? track;

  /// Whether music plays: the button shows pause.
  final bool playing;

  /// Share of the current track played, 0–1 (the progress line).
  final double progress;

  /// Shows "Now playing" in place of the artist (the track just changed).
  final bool showTrackTitle;

  final VoidCallback? onOpenPlayer;
  final VoidCallback? onPlayPause;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  /// Makes the sleeve a [Hero] with this tag, so it grows into Now
  /// Playing's large sleeve; null for none.
  final Object? sleeveHeroTag;

  /// How far a swipe must go, or how fast it must be let go, to change the
  /// track: one touch target, or a fling.
  static const double swipeDistance = OffbeatPressable.minTarget;
  static const double swipeVelocity = 700;

  /// The tabs, in bar order.
  static final List<ShellTab> tabs = ShellTab.of(AppMode.studio);

  /// The line under the title: the artist, and "On Living room TV" after
  /// it while casting (WI-063).
  static String artistLine(AppLocalizations l10n, DockTrack track) {
    final device = track.castingTo;
    if (device == null) return track.artist;
    final casting = l10n.dockCastingTo(device);
    return track.artist.isEmpty ? casting : '${track.artist} · $casting';
  }

  /// Gap between the screen's sides and the dock (`kit.js`: 12).
  static const double sideMargin = OffbeatSpacing.s12;

  /// Gap between the bottom of the screen and the dock (`kit.js`: 22); the
  /// shell raises it above a taller system navigation bar.
  static const double bottomMargin = OffbeatDockGeometry.bottomMargin;

  /// Corner radius of the panel (`kit.js`: 28, the sheets' radius).
  static const double radius = OffbeatRadii.sheet;

  /// Mini-player row: padding (`kit.js`: `8px 6px 8px 10px`), gap 10, the
  /// sleeve's edge.
  static const double rowPaddingTop = OffbeatSpacing.s8;
  static const double rowPaddingEnd = 6;
  static const double rowPaddingStart = 10;
  static const double rowGap = 10;
  static const double sleeveSize = 40;

  /// The artboard's button circle and its 48 px target: the target takes
  /// this much of the space around the circle on each side.
  static const double _overhang =
      (OffbeatPressable.minTarget - OffbeatIconButton.defaultSize) / 2;

  /// Transport icon size (`kit.js`: 20).
  static const double transportIconSize = 20;

  /// Progress line: height, inset from the panel's sides (`kit.js`: 2, 14).
  static const double progressHeight = 2;
  static const double progressInset = 14;

  /// Tab bar: padding (`kit.js`: `2px 6px 4px`), tab height, the icon pill
  /// (52 × 28, 14 px corners), icon size, gap between pill and name.
  static const double tabBarPaddingTop = 2;
  static const double tabBarPaddingSide = 6;
  static const double tabBarPaddingBottom = OffbeatSpacing.s4;
  static const double tabHeight = 56;
  static const double tabPillWidth = 52;
  static const double tabPillHeight = 28;

  /// Space kept clear on each side of a tab's name, so names scaled down to
  /// fit a large text scale never run into each other (WI-051: at 2.0 on a
  /// 360 px phone they read "HomeSearchLibraryStudio").
  static const double tabLabelInset = 2;
  static const double tabIconSize = 20;
  static const double tabLabelGap = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = this.track;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.dockLabel,
      child: OffbeatDockSurface(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (track != null) ...[
              _MiniPlayer(
                track: track,
                playing: playing,
                showTrackTitle: showTrackTitle,
                onOpenPlayer: onOpenPlayer,
                onPlayPause: onPlayPause,
                onPrevious: onPrevious,
                onNext: onNext,
                sleeveHeroTag: sleeveHeroTag,
              ),
              _ProgressLine(progress: progress),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(
                tabBarPaddingSide,
                tabBarPaddingTop,
                tabBarPaddingSide,
                tabBarPaddingBottom,
              ),
              child: Row(
                children: [
                  for (final tab in tabs)
                    Expanded(
                      child: _StudioTab(
                        tab: tab,
                        label: tab.labelIn(l10n),
                        open: tab == currentTab,
                        onPressed: () => _selectTab(tab),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectTab(ShellTab tab) {
    if (tab != currentTab) HapticFeedback.selectionClick();
    onTabSelected(tab);
  }
}

/// The mini-player row: the link to Now Playing (sleeve, title, artist),
/// then previous, play / pause and next. A horizontal swipe anywhere on the
/// row changes the track; the link's content follows the finger, clipped to
/// the link, while the buttons stay.
class _MiniPlayer extends StatefulWidget {
  const _MiniPlayer({
    required this.track,
    required this.playing,
    required this.showTrackTitle,
    required this.onOpenPlayer,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.sleeveHeroTag,
  });

  final DockTrack track;
  final bool playing;
  final bool showTrackTitle;
  final VoidCallback? onOpenPlayer;
  final VoidCallback? onPlayPause;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final Object? sleeveHeroTag;

  @override
  State<_MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<_MiniPlayer> {
  static const double _overhang = StudioDock._overhang;

  /// How far the finger has moved the track, in logical pixels (+ = right).
  double _dx = 0;
  bool _dragging = false;

  void _dragStart(DragStartDetails _) => setState(() => _dragging = true);

  void _dragUpdate(DragUpdateDetails details) =>
      setState(() => _dx += details.primaryDelta ?? 0);

  void _dragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Toward the start of the line: next; toward its end: previous.
    final towardStart = rtl ? 1 : -1;
    final VoidCallback? action;
    if (_dx * towardStart >= StudioDock.swipeDistance ||
        velocity * towardStart >= StudioDock.swipeVelocity) {
      action = widget.onNext;
    } else if (-_dx * towardStart >= StudioDock.swipeDistance ||
        -velocity * towardStart >= StudioDock.swipeVelocity) {
      action = widget.onPrevious;
    } else {
      action = null;
    }
    setState(() {
      _dragging = false;
      _dx = 0;
    });
    action?.call();
  }

  void _dragCancel() => setState(() {
    _dragging = false;
    _dx = 0;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    // With reduce motion the track does not follow the finger.
    final offset = OffbeatDockMotion.reduceMotionOf(context) ? 0.0 : _dx;
    final _MiniPlayer(
      :track,
      :playing,
      :showTrackTitle,
      :onOpenPlayer,
      :onPlayPause,
      :onPrevious,
      :onNext,
    ) = widget;
    final row = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        StudioDock.rowPaddingStart,
        StudioDock.rowPaddingTop - _overhang,
        StudioDock.rowPaddingEnd - _overhang,
        StudioDock.rowPaddingTop - _overhang,
      ),
      child: Row(
        children: [
          Expanded(
            child: _OpenPlayerLink(
              track: track,
              showTrackTitle: showTrackTitle,
              onPressed: onOpenPlayer,
              offset: offset,
              animateOffset: !_dragging,
              sleeveHeroTag: widget.sleeveHeroTag,
            ),
          ),
          const SizedBox(width: StudioDock.rowGap - _overhang),
          OffbeatIconButton(
            icon: OffbeatIcons.skipBack,
            semanticLabel: l10n.controlPreviousTrack,
            onPressed: onPrevious,
            iconSize: StudioDock.transportIconSize,
            color: t.text1,
            filled: true,
          ),
          const SizedBox(width: StudioDock.rowGap - _overhang * 2),
          OffbeatPlayPauseButton(
            playing: playing,
            onPressed: onPlayPause,
            playLabel: l10n.controlPlay,
            pauseLabel: l10n.controlPause,
          ),
          const SizedBox(width: StudioDock.rowGap - _overhang * 2),
          OffbeatIconButton(
            icon: OffbeatIcons.skipForward,
            semanticLabel: l10n.controlNextTrack,
            onPressed: onNext,
            iconSize: StudioDock.transportIconSize,
            color: t.text1,
            filled: true,
          ),
        ],
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _dragStart,
      onHorizontalDragUpdate: _dragUpdate,
      onHorizontalDragEnd: _dragEnd,
      onHorizontalDragCancel: _dragCancel,
      child: row,
    );
  }
}

/// The sleeve, the title (label, `text-1`) and the artist (micro, `text-2`),
/// one line each and cut with an ellipsis as drawn; one link, read as "Open
/// player. `title` by `artist`". A new track cross-fades in; just after a
/// change the second line reads "Now playing", announced as a live region.
/// The content is moved by [offset] (a swipe), clipped to the link; it
/// eases back over `motion-standard` once let go ([animateOffset]). Only
/// the current track's sleeve is the [Hero] while tracks cross-fade.
class _OpenPlayerLink extends StatelessWidget {
  const _OpenPlayerLink({
    required this.track,
    required this.showTrackTitle,
    required this.onPressed,
    required this.offset,
    required this.animateOffset,
    required this.sleeveHeroTag,
  });

  final DockTrack track;
  final bool showTrackTitle;
  final VoidCallback? onPressed;
  final double offset;
  final bool animateOffset;
  final Object? sleeveHeroTag;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final fade = OffbeatDockMotion.fadeDurationOf(context);
    return Semantics(
      container: true,
      liveRegion: showTrackTitle,
      child: OffbeatPressable(
        onPressed: onPressed,
        semanticLabel: l10n.discOpenPlayer(
          track.title,
          StudioDock.artistLine(l10n, track),
        ),
        excludeChildSemantics: true,
        isLink: true,
        builder: (context, states) => FocusRing(
          visible: states.contains(WidgetState.focused),
          radius: OffbeatRadii.sleeveSmall,
          child: ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: offset),
              duration: animateOffset ? OffbeatMotion.standard : Duration.zero,
              curve: OffbeatMotion.curve,
              builder: (context, dx, child) =>
                  Transform.translate(offset: Offset(dx, 0), child: child),
              child: AnimatedSwitcher(
                duration: fade,
                switchInCurve: OffbeatMotion.curve,
                switchOutCurve: OffbeatMotion.curve,
                // The outgoing track's sleeve is no Hero: one sleeve per tag.
                layoutBuilder: (current, previous) => Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    for (final child in previous)
                      HeroMode(key: child.key, enabled: false, child: child),
                    if (current != null)
                      HeroMode(key: current.key, child: current),
                  ],
                ),
                child: Row(
                  key: ValueKey(track),
                  children: [
                    _hero(
                      OffbeatArtwork(
                        image: track.artwork,
                        size: StudioDock.sleeveSize,
                      ),
                    ),
                    const SizedBox(width: StudioDock.rowGap),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: OffbeatType.label.copyWith(color: t.text1),
                          ),
                          AnimatedSwitcher(
                            duration: fade,
                            switchInCurve: OffbeatMotion.curve,
                            switchOutCurve: OffbeatMotion.curve,
                            layoutBuilder: (current, previous) => Stack(
                              alignment: AlignmentDirectional.centerStart,
                              children: [...previous, ?current],
                            ),
                            child: Text(
                              showTrackTitle
                                  ? l10n.dockNowPlaying
                                  : StudioDock.artistLine(l10n, track),
                              key: ValueKey(showTrackTitle),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OffbeatType.micro.copyWith(color: t.text2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero(Widget sleeve) => switch (sleeveHeroTag) {
    final tag? => Hero(tag: tag, child: sleeve),
    null => sleeve,
  };
}

/// How far the track has played: a 2 px line in the accent over
/// `surface-3`, inset 14 px from the panel's sides. Decorative (the player
/// reads the position).
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: StudioDock.progressInset,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(StudioDock.progressHeight / 2),
          child: SizedBox(
            height: StudioDock.progressHeight,
            child: ColoredBox(
              color: colors.tokens.surface3,
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: progress.clamp(0.0, 1.0),
                child: ColoredBox(color: colors.accent),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One tab: its icon in a 52 × 28 pill over its name (micro, semibold). The
/// open tab's pill is the soft accent, icon and name in the accent; the
/// pill's colour changes over `motion-standard` (120 ms with reduce
/// motion). The name scales down rather than being cut when it does not fit
/// (a large text scale); it is read in full.
class _StudioTab extends StatelessWidget {
  const _StudioTab({
    required this.tab,
    required this.label,
    required this.open,
    required this.onPressed,
  });

  final ShellTab tab;
  final String label;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: label,
      selected: open,
      excludeChildSemantics: true,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final content = open ? colors.accent : colors.tokens.text2;
        final soft = OffbeatDockSurface.softAccentOf(context);
        final Color pill = open
            ? (pressed ? ControlColors.pressedFill(soft, content) : soft)
            : (pressed ? colors.pressedSurface : soft.withValues(alpha: 0));
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: StudioDock.tabHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FocusRing(
                visible: states.contains(WidgetState.focused),
                child: AnimatedContainer(
                  duration: pressed
                      ? OffbeatMotion.micro
                      : OffbeatDockMotion.fadeDurationOf(context),
                  curve: OffbeatMotion.curve,
                  width: StudioDock.tabPillWidth,
                  height: StudioDock.tabPillHeight,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: pill,
                    shape: const StadiumBorder(),
                  ),
                  child: OffbeatIcon(
                    tab.icon,
                    size: StudioDock.tabIconSize,
                    color: content,
                  ),
                ),
              ),
              const SizedBox(height: StudioDock.tabLabelGap),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: StudioDock.tabLabelInset,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: OffbeatType.micro.copyWith(
                      color: content,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
