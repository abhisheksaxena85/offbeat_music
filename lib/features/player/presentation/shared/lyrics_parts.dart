import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/lyric_lines.dart';
import 'lyrics_controller.dart';

// The Lyrics tab of the Up Next sheet (S-33; WI-037), from `A-S33-Lyrics` /
// `B-S33-Lyrics` (`gen/s_core.js` `nowPlaying`, `lyricList`): the lines in
// display-m, 8 apart, inside 12 20 8 padding.

/// The Lyrics tab's content, one sliver:
///
/// - Synced lyrics: the line sung now in the accent ("the current lyric
///   line", §2.2), the lines sung in `text-3`, the lines to come in
///   `text-2`, each colour change over 300 ms (120 with reduce motion). When
///   the line changes, the list slides it to [readingPosition] of the
///   visible height over `motion-standard` (with reduce motion it moves at
///   once and the colours fade). A tap on a line plays from it. After the
///   person scrolls, the list stops following until the next line after
///   [followPause].
/// - Plain lyrics: the lines in `text-1`, a plain scroll.
/// - None: "No lyrics for this song".
///
/// [onShare] (Studio): "Share lines" under the lines (→ S-38, WI-049).
/// With it, lines can be picked for the share card
/// ([lyricsSelectionProvider]): a long press picks or unpicks a line; while
/// a line is picked, a tap does too (instead of seeking); plain lines are
/// picked with a tap. A picked line sits on `surface-3` (no accent: §2.2)
/// and the button reads "Share 2 lines".
/// Translation is hidden (ADR-008).
class LyricsView extends ConsumerStatefulWidget {
  const LyricsView({super.key, this.onShare});

  final VoidCallback? onShare;

  /// Where the current line's top sits, as a share of the visible height.
  static const double readingPosition = 0.3;

  /// How long following stops after the person scrolls.
  static const Duration followPause = Duration(seconds: 4);

  /// The colour change of a line (`transition: color .3s`).
  static const Duration colourChange = Duration(milliseconds: 300);

  /// Space above and below each line (`padding: 8px 0`).
  static const double lineGap = OffbeatSpacing.s8;

  /// Key of line [i]'s row.
  static Key lineKey(int i) => ValueKey('LyricsView.line$i');

  /// How far a picked line's background reaches past its words, each side.
  static const double pickedInset = OffbeatSpacing.s8;

  @override
  ConsumerState<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends ConsumerState<LyricsView> {
  final _keys = <GlobalKey>[];
  LyricLines? _keyedFor;
  DateTime? _scrolledAt;

  List<GlobalKey> _keysFor(LyricLines lines) {
    if (!identical(lines, _keyedFor)) {
      _keyedFor = lines;
      _keys
        ..clear()
        ..addAll([for (final _ in lines.lines) GlobalKey()]);
    }
    return _keys;
  }

  void _follow(int? line, {bool force = false}) {
    if (line == null || line >= _keys.length) return;
    final scrolledAt = _scrolledAt;
    if (!force &&
        scrolledAt != null &&
        DateTime.now().difference(scrolledAt) < LyricsView.followPause) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[line].currentContext;
      if (!mounted || target == null) return;
      final scrollable = Scrollable.maybeOf(target);
      final box = target.findRenderObject();
      final view = scrollable?.context.findRenderObject();
      if (scrollable == null || box is! RenderBox || view is! RenderBox) {
        return;
      }
      // The line's top to [readingPosition] of the visible height.
      final position = scrollable.position;
      final top =
          box.localToGlobal(Offset.zero).dy -
          view.localToGlobal(Offset.zero).dy;
      final goal =
          (position.pixels +
                  top -
                  view.size.height * LyricsView.readingPosition)
              .clamp(position.minScrollExtent, position.maxScrollExtent);
      if ((goal - position.pixels).abs() < 0.5) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        position.jumpTo(goal);
      } else {
        unawaited(
          position.animateTo(
            goal,
            duration: OffbeatMotion.standard,
            curve: OffbeatMotion.curve,
          ),
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Opened on a song in progress: the current line at its place at once.
    _follow(ref.read(lyricsCurrentLineProvider), force: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    ref.listen(lyricsCurrentLineProvider, (_, line) => _follow(line));
    final lines = ref.watch(lyricsLinesProvider);
    final current = ref.watch(lyricsCurrentLineProvider);
    final actions = ref.watch(lyricsActionsProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selectable = widget.onShare != null;
    final picked = selectable
        ? ref.watch(lyricsSelectionProvider)
        : const <int>{};
    void toggle(int i) => ref.read(lyricsSelectionProvider.notifier).toggle(i);

    if (lines == null) return const SliverToBoxAdapter();
    if (lines.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s24,
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s24,
          ),
          child: Text(
            l10n.nowPlayingNoLyrics,
            style: OffbeatType.bodyL.copyWith(color: t.text2),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final keys = _keysFor(lines);
    Color colourOf(int i) {
      if (!lines.synced || (picked.contains(i) && i != current)) {
        return t.text1;
      }
      if (current == null || i > current) return t.text2;
      return i == current ? colors.accent : t.text3;
    }

    Widget line(int i) {
      final lyric = lines.lines[i];
      final text = AnimatedDefaultTextStyle(
        duration: reduceMotion ? OffbeatMotion.micro : LyricsView.colourChange,
        style: OffbeatType.displayM.copyWith(color: colourOf(i)),
        child: Text(lyric.text),
      );
      final isPicked = picked.contains(i);
      final padded = Padding(
        padding: const EdgeInsets.symmetric(vertical: LyricsView.lineGap),
        child: SizedBox(width: double.infinity, child: text),
      );
      // A picked line: `surface-3` behind it, reaching past the words
      // without moving them.
      final shown = !isPicked
          ? padded
          : Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -LyricsView.pickedInset,
                  right: -LyricsView.pickedInset,
                  top: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.surface3,
                      borderRadius: BorderRadius.circular(OffbeatRadii.card),
                    ),
                  ),
                ),
                padded,
              ],
            );
      // Studio: the line can be picked for the share card.
      Widget pickable(Widget pressable) => !selectable
          ? pressable
          : MergeSemantics(
              child: Semantics(
                value: isPicked ? l10n.lyricsLineSelected : null,
                onLongPressHint: l10n.lyricsSelectLine,
                onLongPress: () => toggle(i),
                child: GestureDetector(
                  onLongPress: () => toggle(i),
                  child: pressable,
                ),
              ),
            );
      final tapPicks = selectable && (picked.isNotEmpty || !lines.synced);
      return KeyedSubtree(
        key: keys[i],
        child: KeyedSubtree(
          key: LyricsView.lineKey(i),
          child: lyric.text.isEmpty
              // An instrumental break: no words, no target.
              ? const SizedBox(height: LyricsView.lineGap * 2)
              : !lines.synced && !selectable
              ? padded
              : pickable(
                  OffbeatPressable(
                    onPressed: tapPicks
                        ? () => toggle(i)
                        : () => unawaited(actions.seekTo(lyric)),
                    selected: lines.synced && i == current,
                    semanticLabel: lyric.text,
                    semanticHint: tapPicks
                        ? l10n.lyricsSelectLine
                        : l10n.lyricsPlayFromLine,
                    excludeChildSemantics: true,
                    minSize: const Size(
                      OffbeatPressable.minTarget,
                      OffbeatPressable.minTarget,
                    ),
                    builder: (context, states) => FocusRing(
                      visible: states.contains(WidgetState.focused),
                      child: shown,
                    ),
                  ),
                ),
        ),
      );
    }

    final onShare = widget.onShare;
    return SliverToBoxAdapter(
      child: _ScrollWatch(
        onUserScroll: () => _scrolledAt = DateTime.now(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s12,
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < lines.lines.length; i++) line(i),
              if (onShare != null)
                Padding(
                  // 14 above the pill, less the 2 px its target adds.
                  padding: const EdgeInsets.only(top: 12),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OffbeatPillButton(
                      label: picked.isEmpty
                          ? l10n.lyricsShareLines
                          : l10n.lyricsShareSelected(picked.length),
                      icon: OffbeatIcons.share2,
                      size: OffbeatPillSize.small,
                      variant: OffbeatPillVariant.secondaryOnSheet,
                      isLink: true,
                      onPressed: onShare,
                    ),
                  ),
                ),
              // Room under synced lines, so the last ones can reach the
              // reading position too.
              if (lines.synced)
                SizedBox(
                  height:
                      MediaQuery.sizeOf(context).height *
                      (1 - LyricsView.readingPosition) /
                      2,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tells when the person drags the sheet's list (not when it scrolls by
/// itself): listens to the enclosing scrollable's position.
class _ScrollWatch extends StatefulWidget {
  const _ScrollWatch({required this.onUserScroll, required this.child});

  final VoidCallback onUserScroll;
  final Widget child;

  @override
  State<_ScrollWatch> createState() => _ScrollWatchState();
}

class _ScrollWatchState extends State<_ScrollWatch> {
  ScrollPosition? _position;

  void _changed() {
    final position = _position;
    if (position != null &&
        position.userScrollDirection != ScrollDirection.idle) {
      widget.onUserScroll();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (!identical(position, _position)) {
      _position?.removeListener(_changed);
      _position = position?..addListener(_changed);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
