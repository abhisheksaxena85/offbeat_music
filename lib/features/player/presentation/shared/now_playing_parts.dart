import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/accent/animated_accent.dart';
import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/glow.dart';
import '../../../../design/components/music/seek_bar.dart';
import '../../../../design/components/music/sleeve_hero.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/shared/daily_mixes.dart';
import '../../domain/repeat_mode.dart';
import 'now_playing_controller.dart';

// The parts both Now Playing layouts share (S-30; WI-036), from
// `A-S30-NowPlaying` / `B-S30-NowPlaying` (`gen/s_core.js` `nowPlaying`):
// the frame (accent, glow, status bar), the top row, the sleeve row, the
// title block with like, the seek bar and the transport. Each mode's layout
// places them with its [NowPlayingMetrics], so the transport sits at the
// same height in both (y = 600 on the artboards' 390 × 844 phone).

/// Where the parts sit in each mode (the artboards' 390 × 844 phone, 54 px
/// status bar). Simple: 310 px sleeve, 8 above it, 24 / 26 / 26 between
/// sleeve, title, seek and transport. Studio: 280 px sleeve, 16 below it,
/// the chips row, 14 / 20 above seek and transport, and the waveform's
/// taller seek area. Both put the transport's top at [transportTop].
final class NowPlayingMetrics {
  const NowPlayingMetrics._({
    required this.sleeveSize,
    required this.aboveSleeve,
    required this.belowSleeve,
    required this.afterTitle,
    required this.aboveSeek,
    required this.seekHeight,
    required this.seekOverhang,
    required this.aboveTransport,
  });

  /// `A-S30-NowPlaying`.
  static const simple = NowPlayingMetrics._(
    sleeveSize: 310,
    aboveSleeve: 8,
    belowSleeve: 24,
    afterTitle: 0,
    aboveSeek: 26,
    seekHeight: simpleSeekHeight,
    seekOverhang: OffbeatSeekBar.hitOverhang,
    aboveTransport: 26,
  );

  /// `B-S30-NowPlaying`: the chips row follows the title. The artboard
  /// draws it 10 below the title, 32 tall, 14 above the seek; here its
  /// 48 px targets need a 2 + 48 block, so the seek's band starts 6 below
  /// it (10 + 32 + 14 = 2 + 48 + 6) and the chips stay where drawn.
  static const studio = NowPlayingMetrics._(
    sleeveSize: 280,
    aboveSleeve: 0,
    belowSleeve: 16,
    afterTitle: studioChipsBlock,
    aboveSeek: 6,
    seekHeight: studioSeekHeight,
    seekOverhang: OffbeatSeekBar.waveformOverhang,
    aboveTransport: 20,
  );

  /// The large sleeve's edge (narrower screens keep the 20 px margins).
  final double sleeveSize;
  final double aboveSleeve;
  final double belowSleeve;

  /// Room taken after the title block (Studio's chips row).
  final double afterTitle;
  final double aboveSeek;

  /// The seek area from the top of its bar band to the bottom of its time
  /// labels.
  final double seekHeight;

  /// How far the seek's 48 px target reaches above its band (the plain
  /// bar's 20 px band: 14; the waveform's 44 px band: 2).
  final double seekOverhang;
  final double aboveTransport;

  /// The top row (`kit.js`: 48).
  static const double topBarHeight = 48;

  /// The title block (34 / 36 title, 4, 22 artist line).
  static const double titleHeight = 62;

  /// Studio's chips row as drawn: 10 above, 32 tall; laid out as a block
  /// of [studioChipsTop] + a 48 px target row.
  static const double studioChipsGap = 10;
  static const double studioChipsHeight = 32;
  static const double studioChipsTop =
      studioChipsGap - (OffbeatPressable.minTarget - studioChipsHeight) / 2;
  static const double studioChipsBlock =
      studioChipsTop + OffbeatPressable.minTarget;

  /// Simple's seek: the 20 px band, 8, the 14 px time line.
  static const double simpleSeekHeight =
      OffbeatSeekBar.band + OffbeatSeekBar.timesGap + timeLineHeight;

  /// Studio's waveform seek: the 44 px wave, 6, the 14 px time line.
  static const double studioSeekHeight =
      OffbeatSeekBar.waveformBand +
      OffbeatSeekBar.waveformTimesGap +
      timeLineHeight;

  /// Line height of micro type (11 / 14).
  static const double timeLineHeight = 14;

  /// The transport row: 44 toggles, 56 skips, the 76 play button.
  static const double transportHeight = 76;
  static const double playSize = 76;
  static const double playGlyph = 30;
  static const double playPausedRadius = 24;
  static const double skipSize = 56;
  static const double skipGlyph = 28;
  static const double toggleGlyph = 20;

  /// The like heart (26 px in a 44 px circle).
  static const double likeGlyph = 26;

  /// Space between the sleeve and the next track's, which peeks at 55 %
  /// opacity, scaled to 92 % from its leading edge.
  static const double sleeveGap = 16;
  static const double nextSleeveOpacity = 0.55;
  static const double nextSleeveScale = 0.92;

  /// The "Playing from" link's widest name line (`kit.js`: 240).
  static const double albumLinkMaxWidth = 240;

  /// Distance from the top of the safe area to the transport's top on the
  /// artboard's phone, for [metrics]: 600 − 54 in both modes.
  static double transportTop(NowPlayingMetrics metrics) =>
      topBarHeight +
      metrics.aboveSleeve +
      metrics.sleeveSize +
      metrics.belowSleeve +
      titleHeight +
      metrics.afterTitle +
      metrics.aboveSeek +
      metrics.seekHeight +
      metrics.aboveTransport;
}

/// Now Playing's frame: the current track's accent, cross-fading over
/// 600 ms on a track change (120 ms with reduce motion; `AnimatedAccent`,
/// WI-016), the glow from the top in that accent's glow colour over `bg`
/// ([OffbeatGlow]), the status-bar icons for the theme, and [child] below
/// the status bar.
class NowPlayingFrame extends ConsumerWidget {
  const NowPlayingFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnimatedAccent(
      palette: ref.watch(nowPlayingAccentProvider),
      child: Builder(
        builder: (context) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              body: OffbeatGlow(child: SafeArea(bottom: false, child: child)),
            ),
          );
        },
      ),
    );
  }
}

/// Now Playing with nothing queued (opened from a link, or the queue
/// ended empty): the top row to close it and a short note.
class NowPlayingNothing extends StatelessWidget {
  const NowPlayingNothing({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return NowPlayingSwipeToClose(
      onClose: onClose,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NowPlayingTopBar(source: null, onClose: onClose),
            OffbeatEmptyState(
              title: l10n.nowPlayingNothingPlaying,
              body: l10n.nowPlayingNothingPlayingBody,
            ),
          ],
        ),
      ),
    );
  }
}

/// The top row: close (chevron down), "Playing from" and where the queue
/// was started ([NowPlayingSource]: a playlist, mix, Liked songs, an artist
/// or the track's album) as one link, and More options.
class NowPlayingTopBar extends StatelessWidget {
  const NowPlayingTopBar({
    super.key,
    required this.source,
    required this.onClose,
    this.onOpenSource,
    this.onMoreOptions,
  });

  /// What "Playing from" names; null or an album without a name hides
  /// the link.
  final NowPlayingSource? source;
  final VoidCallback onClose;
  final VoidCallback? onOpenSource;
  final VoidCallback? onMoreOptions;

  /// [source]'s name and the link's accessible name; null when it has no
  /// name to show.
  static ({String name, String semanticLabel})? textOf(
    AppLocalizations l10n,
    NowPlayingSource? source,
  ) {
    String playlist(String name) => l10n.nowPlayingPlayingFromPlaylist(name);
    return switch (source) {
      null => null,
      NowPlayingAlbumSource(:final album) =>
        album.isEmpty
            ? null
            : (
                name: album,
                semanticLabel: l10n.nowPlayingPlayingFromAlbum(album),
              ),
      NowPlayingPlaylistSource(:final name) => (
        name: name,
        semanticLabel: playlist(name),
      ),
      NowPlayingMixSource(:final kind) => () {
        final name = switch (kind) {
          GenreMixKind(:final genre) => l10n.homeGenreMix(genre),
          LibraryMixKind(:final number) => l10n.homeLibraryMix(number),
        };
        return (name: name, semanticLabel: playlist(name));
      }(),
      NowPlayingLikedSource() => (
        name: l10n.likedSongs,
        semanticLabel: playlist(l10n.likedSongs),
      ),
      NowPlayingArtistSource(:final name) => (
        name: name,
        semanticLabel: l10n.nowPlayingPlayingFromArtist(name),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final text = textOf(l10n, source);
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: NowPlayingMetrics.topBarHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s8),
        child: Row(
          children: [
            OffbeatIconButton(
              icon: OffbeatIcons.chevronDown,
              semanticLabel: l10n.nowPlayingClose,
              onPressed: onClose,
            ),
            Expanded(
              child: text == null
                  ? const SizedBox.shrink()
                  : OffbeatPressable(
                      onPressed: onOpenSource,
                      isLink: true,
                      semanticLabel: text.semanticLabel,
                      excludeChildSemantics: true,
                      builder: (context, states) => FocusRing(
                        visible: states.contains(WidgetState.focused),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: NowPlayingMetrics.albumLinkMaxWidth,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.nowPlayingPlayingFrom,
                                  style: OffbeatType.micro.copyWith(
                                    color: t.text2,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                Text(
                                  text.name,
                                  style: OffbeatType.label.copyWith(
                                    color: t.text1,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.ellipsis,
              semanticLabel: l10n.nowPlayingMoreOptions,
              onPressed: onMoreOptions,
            ),
          ],
        ),
      ),
    );
  }
}

/// The sleeve row: the current track's large sleeve (the Hero the dock's
/// sleeve grows into) and, 16 px after it, the next track's sleeve peeking
/// in at 55 % and 92 % from its leading edge; tapping it plays the next
/// track. The row is as tall as the sleeve and cut at the screen's edge.
class NowPlayingSleeveRow extends StatelessWidget {
  const NowPlayingSleeveRow({
    super.key,
    required this.track,
    required this.next,
    required this.size,
    required this.onNext,
  });

  final NowPlayingTrack track;
  final NowPlayingTrack? next;
  final double size;
  final VoidCallback onNext;

  /// [design] on a phone [width] wide, keeping the 20 px margins.
  static double sizeFor(double design, double width) {
    final fits = width - OffbeatSpacing.screenMargin * 2;
    return fits < design ? (fits < 0 ? 0 : fits) : design;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final next = this.next;
    return SizedBox(
      height: size,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          PositionedDirectional(
            start: OffbeatSpacing.screenMargin,
            top: 0,
            width: size,
            height: size,
            child: OffbeatSleeveHero(
              image: track.image,
              size: size,
              semanticLabel: track.album.isEmpty
                  ? null
                  : l10n.nowPlayingAlbumCover(track.album),
            ),
          ),
          if (next != null)
            PositionedDirectional(
              start:
                  OffbeatSpacing.screenMargin +
                  size +
                  NowPlayingMetrics.sleeveGap,
              top: 0,
              width: size,
              height: size,
              child: OffbeatPressable(
                key: const ValueKey('NowPlayingSleeveRow.next'),
                onPressed: onNext,
                semanticLabel: l10n.controlNextTrack,
                excludeChildSemantics: true,
                builder: (context, states) => Opacity(
                  opacity: NowPlayingMetrics.nextSleeveOpacity,
                  child: Transform.scale(
                    scale: NowPlayingMetrics.nextSleeveScale,
                    alignment: AlignmentDirectional.centerStart.resolve(
                      Directionality.of(context),
                    ),
                    child: OffbeatArtwork(image: next.image, size: size),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The title block: the title in display-l and the artist as a link under
/// it, and the like heart at the end (filled in the accent when liked; a
/// light tap, §6).
///
/// The artist's 48 px target reaches up over the title's lower part (the
/// artboard's link reaches 11 px above and below its line, outside the
/// block, where Flutter cannot take taps), so the block keeps its 62 px.
/// A screen reader reads the title, then the artist (ordered by position
/// alone, the higher-reaching target came first: WI-051 audit A8).
class NowPlayingTitleBlock extends StatelessWidget {
  const NowPlayingTitleBlock({
    super.key,
    required this.track,
    required this.liked,
    required this.onLike,
    this.onOpenArtist,
  });

  final NowPlayingTrack track;
  final bool liked;

  /// Null when the track cannot be liked (not a library track).
  final VoidCallback? onLike;
  final VoidCallback? onOpenArtist;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final onLike = this.onLike;
    final artistStyle = OffbeatType.bodyL.copyWith(color: t.text2);
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: NowPlayingMetrics.titleHeight,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: OffbeatSpacing.screenMargin,
          end: OffbeatSpacing.s12,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          container: true,
                          sortKey: const OrdinalSortKey(0),
                          child: Text(
                            track.title,
                            style: OffbeatType.displayL.copyWith(
                              color: t.text1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: OffbeatSpacing.s4),
                        // Lays the line out; the link below draws it.
                        ExcludeSemantics(
                          child: Opacity(
                            opacity: 0,
                            child: Text(
                              track.artist,
                              style: artistStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (track.artist.isNotEmpty)
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        bottom: 0,
                        child: Semantics(
                          container: true,
                          sortKey: const OrdinalSortKey(1),
                          child: Align(
                            alignment: AlignmentDirectional.bottomStart,
                            child: OffbeatPressable(
                              onPressed: onOpenArtist,
                              isLink: true,
                              semanticLabel: track.artist,
                              excludeChildSemantics: true,
                              builder: (context, states) => SizedBox(
                                height: OffbeatPressable.minTarget,
                                child: Align(
                                  alignment: AlignmentDirectional.bottomStart,
                                  widthFactor: 1,
                                  child: FocusRing(
                                    visible: states.contains(
                                      WidgetState.focused,
                                    ),
                                    child: Text(
                                      track.artist,
                                      style: artistStyle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: OffbeatSpacing.s8),
            OffbeatIconButton(
              icon: OffbeatIcons.heart,
              semanticLabel: l10n.nowPlayingLike,
              iconSize: NowPlayingMetrics.likeGlyph,
              selected: liked,
              selectedColor: colors.accent,
              onPressed: onLike == null
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      onLike();
                    },
            ),
          ],
        ),
      ),
    );
  }
}

/// The seek bar on the current track: follows the position, shows the
/// finger's place while dragging, and seeks when the drag or tap ends,
/// holding that place until the player has moved (no jump back).
///
/// [builder] draws the bar (Simple's [OffbeatSeekBar]; Studio's waveform
/// in its layout) from the shown position and the callbacks.
class NowPlayingSeek extends ConsumerStatefulWidget {
  const NowPlayingSeek({super.key, this.builder = plainBar});

  final Widget Function(
    BuildContext context,
    Duration position,
    Duration duration,
    ValueChanged<Duration> onChangeEnd,
  )
  builder;

  /// Simple's bar: [OffbeatSeekBar].
  static Widget plainBar(
    BuildContext context,
    Duration position,
    Duration duration,
    ValueChanged<Duration> onChangeEnd,
  ) => OffbeatSeekBar(
    position: position,
    duration: duration,
    onChangeEnd: duration > Duration.zero ? onChangeEnd : null,
  );

  @override
  ConsumerState<NowPlayingSeek> createState() => _NowPlayingSeekState();
}

class _NowPlayingSeekState extends ConsumerState<NowPlayingSeek> {
  /// Where a seek was asked, shown until the player has done it.
  Duration? _pending;
  int _seeks = 0;

  Future<void> _seek(Duration position) async {
    final seek = ++_seeks;
    setState(() => _pending = position);
    try {
      await ref.read(nowPlayingActionsProvider).seek(position);
    } finally {
      if (mounted && seek == _seeks) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(nowPlayingProgressProvider);
    final fallback = ref.watch(
      nowPlayingTrackProvider.select((t) => t?.duration ?? Duration.zero),
    );
    final duration = progress.duration ?? fallback;
    return widget.builder(
      context,
      _pending ?? progress.position,
      duration,
      (position) => unawaited(_seek(position)),
    );
  }
}

/// The transport: shuffle, previous, play / pause (76 px; round while
/// playing, a rounded square when paused, no morph with reduce motion),
/// next and repeat, spread over the row.
///
/// Shuffle and repeat show "on" as the kit's selected toggle (a surface-3
/// circle, `text-1` icon), not in the accent: §2.2 does not list them.
/// Repeat one adds a small "1" to the repeat icon.
class NowPlayingTransport extends StatelessWidget {
  const NowPlayingTransport({
    super.key,
    required this.playing,
    required this.shuffle,
    required this.repeat,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onShuffle,
    required this.onRepeat,
  });

  final bool playing;
  final bool shuffle;
  final RepeatMode repeat;
  final VoidCallback? onPlayPause;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onShuffle;
  final VoidCallback? onRepeat;

  /// Key of the "1" shown with repeat one.
  static const Key repeatOneKey = NowPlayingRepeatButton.repeatOneKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: NowPlayingMetrics.transportHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OffbeatSpacing.screenMargin,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            NowPlayingShuffleButton(shuffle: shuffle, onPressed: onShuffle),
            OffbeatIconButton(
              icon: OffbeatIcons.skipBack,
              semanticLabel: l10n.controlPreviousTrack,
              size: NowPlayingMetrics.skipSize,
              iconSize: NowPlayingMetrics.skipGlyph,
              filled: true,
              onPressed: onPrevious,
            ),
            OffbeatPlayPauseButton(
              playing: playing,
              onPressed: onPlayPause,
              playLabel: l10n.controlPlay,
              pauseLabel: l10n.controlPause,
              diameter: NowPlayingMetrics.playSize,
              glyphSize: NowPlayingMetrics.playGlyph,
              squaredRadius: NowPlayingMetrics.playPausedRadius,
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.skipForward,
              semanticLabel: l10n.controlNextTrack,
              size: NowPlayingMetrics.skipSize,
              iconSize: NowPlayingMetrics.skipGlyph,
              filled: true,
              onPressed: onNext,
            ),
            NowPlayingRepeatButton(repeat: repeat, onPressed: onRepeat),
          ],
        ),
      ),
    );
  }
}

/// The shuffle toggle (the transport's and Up Next's): a 20 px icon in
/// `text-2`; on, the kit's selected toggle (not the accent, §2.2).
class NowPlayingShuffleButton extends StatelessWidget {
  const NowPlayingShuffleButton({
    super.key,
    required this.shuffle,
    required this.onPressed,
  });

  final bool shuffle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return OffbeatIconButton(
      icon: OffbeatIcons.shuffle,
      semanticLabel: AppLocalizations.of(context).nowPlayingShuffle,
      iconSize: NowPlayingMetrics.toggleGlyph,
      color: t.text2,
      selected: shuffle,
      selectedColor: t.text1,
      onPressed: onPressed,
    );
  }
}

/// The repeat toggle (the transport's and Up Next's): off, all, or one
/// (a small "1" on the icon); on, the kit's selected toggle.
class NowPlayingRepeatButton extends StatelessWidget {
  const NowPlayingRepeatButton({
    super.key,
    required this.repeat,
    required this.onPressed,
  });

  final RepeatMode repeat;
  final VoidCallback? onPressed;

  /// Key of the "1" shown with repeat one.
  static const Key repeatOneKey = ValueKey('NowPlayingTransport.repeatOne');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    return Stack(
      alignment: Alignment.center,
      children: [
        OffbeatIconButton(
          icon: OffbeatIcons.repeat,
          semanticLabel: switch (repeat) {
            RepeatMode.off => l10n.nowPlayingRepeat,
            RepeatMode.all => l10n.nowPlayingRepeatAll,
            RepeatMode.one => l10n.nowPlayingRepeatOne,
          },
          iconSize: NowPlayingMetrics.toggleGlyph,
          color: t.text2,
          selected: repeat != RepeatMode.off,
          selectedColor: t.text1,
          onPressed: onPressed,
        ),
        if (repeat == RepeatMode.one)
          IgnorePointer(
            child: ExcludeSemantics(
              child: Text(
                '1',
                key: repeatOneKey,
                style: OffbeatType.micro.copyWith(
                  color: t.text1,
                  fontWeight: FontWeight.w800,
                ),
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
      ],
    );
  }
}

/// Now Playing's skeleton, the same in both modes (I-14): the top row, the
/// sleeve row, the title block, [afterTitle] (Studio's chips), the seek
/// area ([seek], [NowPlayingMetrics.seekHeight] tall from its band's top),
/// the transport and [below] (Simple's "Up next" line; Studio's lyric line
/// and tools), placed with [metrics]. Scrolls when the phone is short or
/// the text large. A swipe up from the bottom of its scroll opens
/// [onSwipeUp] (Up Next | Lyrics; owner decision 2026-12-02, WI-038).
class NowPlayingSkeleton extends ConsumerWidget {
  const NowPlayingSkeleton({
    super.key,
    required this.metrics,
    required this.track,
    required this.seek,
    required this.onClose,
    this.onSwipeUp,
    this.onOpenSource,
    this.onOpenArtist,
    this.onMoreOptions,
    this.afterTitle,
    this.below,
  });

  final NowPlayingMetrics metrics;
  final NowPlayingTrack track;

  /// The seek area; it starts [NowPlayingMetrics.seekOverhang] above its
  /// band's top (a 48 px target reaches above the drawn bar).
  final Widget seek;
  final VoidCallback onClose;

  /// Opens Up Next (with Lyrics as its other tab).
  final VoidCallback? onSwipeUp;

  /// Opens what "Playing from" names (`NowPlayingNavigation.openSource`).
  final VoidCallback? onOpenSource;
  final VoidCallback? onOpenArtist;
  final VoidCallback? onMoreOptions;
  final Widget? afterTitle;
  final Widget? below;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(nowPlayingNextProvider);
    final liked = ref.watch(nowPlayingLikedProvider);
    final playing = ref.watch(nowPlayingPlayingProvider);
    final modes = ref.watch(nowPlayingModesProvider);
    final actions = ref.watch(nowPlayingActionsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final sleeve = NowPlayingSleeveRow.sizeFor(metrics.sleeveSize, width);
    return NowPlayingSwipeToClose(
      onClose: onClose,
      onSwipeUp: onSwipeUp,
      child: SingleChildScrollView(
        // Always takes vertical drags, so a pull down at the top closes the
        // player (and a push up at the bottom opens Up Next) even when
        // everything fits.
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NowPlayingTopBar(
              source: ref.watch(nowPlayingSourceProvider),
              onClose: onClose,
              onOpenSource: onOpenSource,
              onMoreOptions: onMoreOptions,
            ),
            SizedBox(height: metrics.aboveSleeve),
            NowPlayingSleeveRow(
              track: track,
              next: next,
              size: sleeve,
              onNext: () => unawaited(actions.next()),
            ),
            SizedBox(height: metrics.belowSleeve),
            NowPlayingTitleBlock(
              track: track,
              liked: liked,
              onLike: track.trackId == null
                  ? null
                  : () => unawaited(actions.toggleLike()),
              onOpenArtist: onOpenArtist,
            ),
            afterTitle ?? SizedBox(height: metrics.afterTitle),
            SizedBox(height: metrics.aboveSeek - metrics.seekOverhang),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OffbeatSpacing.screenMargin,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: metrics.seekOverhang + metrics.seekHeight,
                ),
                child: seek,
              ),
            ),
            SizedBox(height: metrics.aboveTransport),
            NowPlayingTransport(
              playing: playing,
              shuffle: modes.shuffle,
              repeat: modes.repeat,
              onPlayPause: () => unawaited(actions.playPause()),
              onPrevious: () => unawaited(actions.previous()),
              onNext: () => unawaited(actions.next()),
              onShuffle: () => unawaited(actions.toggleShuffle()),
              onRepeat: () => unawaited(actions.cycleRepeat()),
            ),
            ?below,
          ],
        ),
      ),
    );
  }
}

/// Swipe down to close: pulling the screen down from the top of its scroll
/// view moves it with the finger; letting go past [closeDistance], or
/// flinging down faster than [closeVelocity], closes it; otherwise it goes
/// back over `motion-standard`. With reduce motion the screen does not
/// move; the same pull still closes it.
///
/// Swipe up ([onSwipeUp]): pushing the screen up past the bottom of its
/// scroll view by [openDistance], or flinging up faster than
/// [closeVelocity] from there, opens Up Next (`screen-inventory.md`: "swipe
/// up: Up Next | Lyrics"). The screen does not move with it. Horizontal
/// drags (the seek bar, the sleeve row) never reach the scroll view, so
/// neither swipe takes them.
class NowPlayingSwipeToClose extends StatefulWidget {
  const NowPlayingSwipeToClose({
    super.key,
    required this.onClose,
    required this.child,
    this.onSwipeUp,
  });

  final VoidCallback onClose;
  final VoidCallback? onSwipeUp;

  /// A vertical scroll view that always takes drags.
  final Widget child;

  static const double closeDistance = 96;
  static const double closeVelocity = 700;
  static const double openDistance = 64;

  @override
  State<NowPlayingSwipeToClose> createState() => _NowPlayingSwipeToCloseState();
}

class _NowPlayingSwipeToCloseState extends State<NowPlayingSwipeToClose> {
  double _pull = 0;
  bool _dragging = false;
  bool _closed = false;

  /// How far the screen was pushed up past the end of its scroll.
  double _lift = 0;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical || _closed) {
      return false;
    }
    if (widget.onSwipeUp != null &&
        n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll > 0 &&
        n.metrics.extentAfter == 0) {
      _lift += n.overscroll;
    } else if (n is ScrollEndNotification && _lift > 0) {
      final velocity = n.dragDetails?.primaryVelocity ?? 0;
      final open =
          _lift >= NowPlayingSwipeToClose.openDistance ||
          velocity <= -NowPlayingSwipeToClose.closeVelocity;
      _lift = 0;
      if (open) widget.onSwipeUp!();
    }
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0 &&
        n.metrics.extentBefore == 0) {
      setState(() {
        _dragging = true;
        _pull -= n.overscroll;
      });
    } else if (n is ScrollUpdateNotification &&
        _pull > 0 &&
        n.dragDetails != null &&
        (n.scrollDelta ?? 0) > 0) {
      setState(() => _pull = math.max(0, _pull - n.scrollDelta!));
    } else if (n is ScrollEndNotification && (_pull > 0 || _dragging)) {
      final velocity = n.dragDetails?.primaryVelocity ?? 0;
      final close =
          _pull >= NowPlayingSwipeToClose.closeDistance ||
          (_pull > 0 && velocity >= NowPlayingSwipeToClose.closeVelocity);
      setState(() {
        _dragging = false;
        if (!close) _pull = 0;
        _closed = close;
      });
      if (close) widget.onClose();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: reduceMotion ? 0 : _pull),
        duration: _dragging || reduceMotion
            ? Duration.zero
            : OffbeatMotion.standard,
        curve: OffbeatMotion.curve,
        builder: (context, offset, child) =>
            Transform.translate(offset: Offset(0, offset), child: child),
        child: widget.child,
      ),
    );
  }
}
