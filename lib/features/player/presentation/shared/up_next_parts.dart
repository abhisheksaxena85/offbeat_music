import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/accent/animated_accent.dart';
import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/eq_bars.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/elevation.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import 'now_playing_controller.dart';
import 'now_playing_parts.dart';
import 'up_next_controller.dart';
import '../../../library/presentation/shared/display_names.dart';

// The parts both Up Next layouts share (S-32; WI-037), from `A-S32-UpNext`
// / `B-S32-UpNext` (`gen/s_core.js` `nowPlaying`, its sheet): the sheet over
// Now Playing with its two tabs, Up next and Lyrics (S-33), shuffle, repeat
// and the sleep timer, and the queue: the now-playing row and the "Next up"
// rows, reordered with a drag (a selection tick as the row passes another)
// and removed with a swipe.

/// The sheet's two tabs (`design-direction.md` P5: queue and lyrics have
/// fixed homes, the same two tabs in both modes).
enum UpNextTab { upNext, lyrics }

/// What the sheet's header links to (filled by the route).
final class UpNextNavigation {
  const UpNextNavigation({this.openSleepTimer, this.openLyricShare});

  /// S-36 Sleep timer (WI-038).
  final VoidCallback? openSleepTimer;

  /// Studio: S-38 Lyric share card (WI-049), from "Share lines".
  final VoidCallback? openLyricShare;
}

/// The sheet's frame: `surface-2` with 28 px top corners from
/// [top] below the top of the screen to its bottom (the artboard's 118 on
/// the 844 px phone), the handle (10 above, 6 below), [header] pinned under
/// it, then [slivers].
class UpNextSheetFrame extends StatelessWidget {
  const UpNextSheetFrame({
    super.key,
    required this.header,
    required this.slivers,
  });

  final Widget header;
  final List<Widget> slivers;

  /// The sheet's top edge below the top of the screen.
  static const double top = 118;

  /// The handle's space below it (`margin: 10px 0 6px`).
  static const double handleGap = 6;

  /// Space at the end of the content (`padding-bottom: 28px`).
  static const double bottomPadding = 28;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = math.max(media.size.height - top, media.size.height / 2);
    return SizedBox(
      height: height,
      child: OffbeatSheet.slivers(
        semanticLabel: AppLocalizations.of(context).upNextSheetLabel,
        handleGap: handleGap,
        bottomPadding: math.max(media.viewPadding.bottom, bottomPadding),
        header: header,
        slivers: slivers,
      ),
    );
  }
}

/// The sheet's header row (`padding: 4px 12px 4px 16px`): the two tabs, then
/// shuffle, repeat and the sleep timer. Changing tabs gives a selection tick
/// (`design-direction.md` §6).
class UpNextHeader extends ConsumerWidget {
  const UpNextHeader({
    super.key,
    required this.tab,
    required this.onTab,
    required this.navigation,
  });

  final UpNextTab tab;
  final ValueChanged<UpNextTab> onTab;
  final UpNextNavigation navigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final modes = ref.watch(nowPlayingModesProvider);
    final actions = ref.watch(upNextActionsProvider);
    void select(UpNextTab next) {
      if (next == tab) return;
      unawaited(HapticFeedback.selectionClick());
      onTab(next);
    }

    return Padding(
      // The design's 4 12 4 16, less what the 48 px targets reach past the
      // 44 px pills and circles.
      padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 10, 2),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              explicitChildNodes: true,
              // The pills' 2 px margins make the design's 4 px gap.
              child: Wrap(
                children: [
                  UpNextTabButton(
                    label: l10n.upNextTab,
                    selected: tab == UpNextTab.upNext,
                    onPressed: () => select(UpNextTab.upNext),
                  ),
                  UpNextTabButton(
                    label: l10n.upNextLyricsTab,
                    selected: tab == UpNextTab.lyrics,
                    onPressed: () => select(UpNextTab.lyrics),
                  ),
                ],
              ),
            ),
          ),
          NowPlayingShuffleButton(
            shuffle: modes.shuffle,
            onPressed: () => unawaited(actions.toggleShuffle()),
          ),
          NowPlayingRepeatButton(
            repeat: modes.repeat,
            onPressed: () => unawaited(actions.cycleRepeat()),
          ),
          OffbeatIconButton(
            icon: OffbeatIcons.moon,
            semanticLabel: l10n.upNextSleepTimer,
            iconSize: NowPlayingMetrics.toggleGlyph,
            color: t.text2,
            onPressed: navigation.openSleepTimer,
          ),
        ],
      ),
    );
  }
}

/// One tab of the header: a 44 px pill (in a 48 px target), label type,
/// `surface-3` with `text-1` when selected, `text-2` on nothing otherwise.
class UpNextTabButton extends StatelessWidget {
  const UpNextTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  static const double height = 44;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return Semantics(
      container: true,
      child: OffbeatPressable(
        onPressed: onPressed,
        selected: selected,
        semanticLabel: label,
        excludeChildSemantics: true,
        builder: (context, states) => FocusRing(
          visible: states.contains(WidgetState.focused),
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            margin: const EdgeInsets.all(2),
            constraints: const BoxConstraints(minHeight: height),
            padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s16),
            decoration: ShapeDecoration(
              color: states.contains(WidgetState.pressed)
                  ? colors.pressedSurface
                  : selected
                  ? t.surface3
                  : Colors.transparent,
              shape: const StadiumBorder(),
            ),
            // At least 44 tall, the label centred, as wide as the label.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: OffbeatType.label.copyWith(
                    color: selected ? t.text1 : t.text2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A section label in the queue ("Now playing", "Next up"): label type in
/// `text-2`, 20 px in.
class UpNextSectionLabel extends StatelessWidget {
  const UpNextSectionLabel(this.text, {super.key, this.top = 8});

  final String text;

  /// Space above it (8 for the first, 16 for the next ones).
  final double top;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        top,
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s8,
      ),
      child: Semantics(
        header: true,
        child: Text(text, style: OffbeatType.label.copyWith(color: t.text2)),
      ),
    );
  }
}

/// The now-playing row: the 48 px sleeve, the title in the accent ("the
/// current track in a list", §2.2), the artist, and the equalizer bars in
/// the accent (still when paused).
class UpNextNowPlayingRow extends ConsumerWidget {
  const UpNextNowPlayingRow({super.key, required this.track});

  final NowPlayingTrack track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(nowPlayingPlayingProvider);
    return OffbeatListRow(
      title: track.title,
      subtitle: displayArtist(track.artist, AppLocalizations.of(context)),
      lead: OffbeatArtwork(
        image: track.image,
        size: OffbeatRowDensity.simple.sleeveSize,
      ),
      current: true,
      // The bars end 20 from the edge, 12 after the text (the row keeps 10
      // and 2 for a 48 px button).
      trailing: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: OffbeatEqBars(playing: playing),
      ),
    );
  }
}

/// Counts the slots a dragged row passes, for the selection tick
/// (`design-direction.md` §6: "when a dragged row passes another"). The
/// rows are all one height ([start]'s `extent`); the row is over the slot
/// its centre has moved into.
final class UpNextReorderTicker {
  int? _slot;
  int _start = 0;
  int _count = 0;
  double _extent = 1;
  double _moved = 0;

  /// The slot the dragged row is over, or null when no drag is on.
  int? get slot => _slot;

  /// A drag of the row at [index] of [count] rows, each [extent] tall.
  void start(int index, {required int count, required double extent}) {
    _start = index;
    _slot = index;
    _count = count;
    _extent = extent > 0 ? extent : 1;
    _moved = 0;
  }

  /// The row moved [delta] down the list (a finger move, or the list
  /// scrolling under it); true when it went over another row.
  bool move(double delta) {
    final slot = _slot;
    if (slot == null) return false;
    _moved += delta;
    final next = (_start + (_moved / _extent).round()).clamp(0, _count - 1);
    if (next == slot) return false;
    _slot = next;
    return true;
  }

  void end() => _slot = null;
}

/// The queue part of the Up next tab: "Now playing" with its row, then
/// "Next up" with a row per track to come (in play order), or a note when
/// nothing follows.
///
/// - Tapping a row plays it.
/// - Its grip (or a long press on the row) picks it up; dragging moves it,
///   with a selection tick when picked up, each time it passes another row,
///   and when dropped. Screen readers get "Move up" / "Move down".
/// - Swiping a row toward the start removes it (also "Remove from queue"
///   for screen readers); the removal is read out.
///
/// A move or removal shows at once; the list follows the queue again with
/// its next change.
class UpNextQueue extends ConsumerStatefulWidget {
  const UpNextQueue({super.key});

  /// The rows' least height and their sleeve (`min-height: 60px`, 48 px).
  static const double rowHeight = 60;

  /// The key of [entries]' row at [i]: its track and how many times that
  /// track came before it (a track can be queued twice), so it stays when
  /// rows before it move or go.
  static Key keyOf(List<UpNextEntry> entries, int i) {
    final id = entries[i].track.id;
    var seen = 0;
    for (var k = 0; k < i; k++) {
      if (entries[k].track.id == id) seen++;
    }
    return ValueKey('upNext:$id#$seen');
  }

  @override
  ConsumerState<UpNextQueue> createState() => _UpNextQueueState();
}

class _UpNextQueueState extends ConsumerState<UpNextQueue> {
  /// The rows after a move or removal, until the queue changes.
  List<UpNextEntry>? _local;
  final _ticker = UpNextReorderTicker();

  /// The height of the row last touched (the one a drag picks up).
  double _touchedExtent = UpNextQueue.rowHeight;

  void _move(List<UpNextEntry> rows, int from, int to) {
    if (from == to) return;
    final moved = [...rows];
    moved.insert(to, moved.removeAt(from));
    setState(() => _local = moved);
    unawaited(ref.read(upNextActionsProvider).move(from, to));
  }

  void _remove(List<UpNextEntry> rows, int i) {
    final entry = rows[i];
    setState(() => _local = [...rows]..removeAt(i));
    unawaited(ref.read(upNextActionsProvider).remove(entry.index));
    SemanticsService.sendAnnouncement(
      View.of(context),
      AppLocalizations.of(context).upNextRemoved(entry.track.title),
      Directionality.of(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(upNextEntriesProvider, (_, _) {
      if (_local != null) setState(() => _local = null);
    });
    final current = ref.watch(nowPlayingTrackProvider);
    final queued = ref.watch(upNextEntriesProvider);
    final List<UpNextEntry> rows = _local ?? queued;
    final actions = ref.watch(upNextActionsProvider);
    final t = ControlColors.of(context).tokens;

    if (current == null) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(OffbeatSpacing.screenMargin),
          child: Text(
            l10n.nowPlayingNothingPlaying,
            style: OffbeatType.body.copyWith(color: t.text2),
          ),
        ),
      );
    }

    Widget row(BuildContext context, int i) {
      final entry = rows[i];
      final track = entry.track;
      Widget row = Stack(
        children: [
          OffbeatTrackRow(
            title: track.title,
            subtitle: displayArtist(track.artist, l10n),
            artwork: track.image,
            trailing: OffbeatTrackTrailing.drag,
            minHeight: UpNextQueue.rowHeight,
            onTap: () => unawaited(actions.play(entry.index)),
          ),
          // The grip's 48 px target, where the row draws it (10 from the
          // end): a drag there starts at once.
          PositionedDirectional(
            end: OffbeatSpacing.screenMargin - 8 - OffbeatListRow.targetInset,
            top: 0,
            bottom: 0,
            width: OffbeatPressable.minTarget,
            child: ReorderableDragStartListener(
              index: i,
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
        ],
      );
      row = Semantics(
        customSemanticsActions: {
          if (i > 0)
            CustomSemanticsAction(label: l10n.playlistMoveUp): () =>
                _move(rows, i, i - 1),
          if (i < rows.length - 1)
            CustomSemanticsAction(label: l10n.playlistMoveDown): () =>
                _move(rows, i, i + 1),
          CustomSemanticsAction(label: l10n.upNextRemove): () =>
              _remove(rows, i),
        },
        child: row,
      );
      row = Dismissible(
        key: ValueKey('remove:${UpNextQueue.keyOf(rows, i)}'),
        direction: DismissDirection.endToStart,
        background: const _RemoveBackground(),
        onDismissed: (_) => _remove(rows, i),
        child: row,
      );
      final content = row;
      return Builder(
        builder: (context) => Listener(
          onPointerDown: (_) {
            final box = context.findRenderObject();
            if (box is RenderBox && box.hasSize) {
              _touchedExtent = box.size.height;
            }
          },
          child: ReorderableDelayedDragStartListener(index: i, child: content),
        ),
      );
    }

    void tick() => unawaited(HapticFeedback.selectionClick());

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UpNextSectionLabel(l10n.upNextNowPlaying),
              UpNextNowPlayingRow(track: current),
              UpNextSectionLabel(l10n.upNextNextUp, top: OffbeatSpacing.s16),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OffbeatSpacing.screenMargin,
                    vertical: OffbeatSpacing.s8,
                  ),
                  child: Text(
                    l10n.upNextNothingNext,
                    style: OffbeatType.body.copyWith(color: t.text2),
                  ),
                ),
            ],
          ),
        ),
        NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            if (_ticker.move(n.scrollDelta ?? 0)) tick();
            return false;
          },
          child: SliverReorderableList(
            itemCount: rows.length,
            itemBuilder: (context, i) => Listener(
              key: UpNextQueue.keyOf(rows, i),
              onPointerMove: (e) {
                if (_ticker.move(e.delta.dy)) tick();
              },
              child: row(context, i),
            ),
            onReorderStart: (i) {
              _ticker.start(i, count: rows.length, extent: _touchedExtent);
              tick();
            },
            onReorderEnd: (_) {
              _ticker.end();
              tick();
            },
            onReorderItem: (from, to) => _move(rows, from, to),
            proxyDecorator: (child, index, animation) =>
                _DraggedRow(child: child),
          ),
        ),
      ],
    );
  }
}

/// Behind a row being swiped away: `surface-3` with the bin at the end.
class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ColoredBox(
      color: c.surface3,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            end: OffbeatSpacing.screenMargin,
          ),
          child: OffbeatIcon(OffbeatIcons.trash, size: 22, color: c.text1),
        ),
      ),
    );
  }
}

/// A row while it is dragged: on `surface-3` (it floats over the sheet's
/// `surface-2`), with the floating shadow in the light theme.
class _DraggedRow extends StatelessWidget {
  const _DraggedRow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    final light = theme.brightness == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface3,
        boxShadow: light ? OffbeatElevation.lightFloatingShadow : null,
      ),
      child: child,
    );
  }
}

/// The sheet's accent: the current track's, cross-fading as Now Playing's
/// does (it is a route of its own, above Now Playing's frame).
class UpNextAccent extends ConsumerWidget {
  const UpNextAccent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AnimatedAccent(
    palette: ref.watch(nowPlayingAccentProvider),
    child: child,
  );
}

/// The Up Next sheet as a page of its own (S-32 `up-next` and S-33
/// `lyrics` below Now Playing): a modal bottom sheet on the theme's scrim,
/// dragged down or tapped outside to close; with reduce motion it appears
/// without sliding.
class UpNextSheetPage extends Page<void> {
  const UpNextSheetPage({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Route<void> createRoute(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ModalBottomSheetRoute<void>(
      settings: this,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: c.scrim,
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: builder,
    );
  }
}
