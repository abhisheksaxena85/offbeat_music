import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/elevation.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/shared/daily_mixes.dart';
import '../../../playlists/domain/smart_playlist_rule.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import 'album_parts.dart';
import 'library_parts.dart';
import 'playlist_controller.dart';
import 'smart_playlist_form.dart' show smartSortLabel;
import '../../../../design/theme/sleeve_shape.dart';
import 'song_artwork.dart';
import 'display_names.dart';

// The Playlist screen's parts (S-21; WI-035), shared by Simple's and
// Studio's layouts (`simple/simple_playlist_view.dart`, `studio/`); each
// layout sets the sizes ([PlaylistLook]) and Studio adds its sort row.

/// What the Playlist screen's taps do ([PlaylistPage] wires them).
final class PlaylistActions {
  const PlaylistActions({
    required this.onBack,
    required this.onPlay,
    required this.onShuffle,
    required this.onPlayAt,
    required this.onTrackOptions,
    required this.onSort,
    required this.onMove,
    required this.onRemove,
    required this.onRetry,
    this.onOptions,
    this.onSelect,
    this.onAddSongs,
  });

  final VoidCallback onBack;

  /// Studio's "Select" (sort row): Select mode on the songs as shown
  /// (S-75, WI-046); null hides the button.
  final VoidCallback? onSelect;

  /// "Add songs" beside Shuffle (an app playlist that is not smart; owner
  /// decision 2026-12-02, WI-046): the Library's songs in Select mode with
  /// one action, "Add to `playlist`"; null hides the button.
  final VoidCallback? onAddSongs;

  /// "More options" in the top bar: the playlist's options sheet (an app
  /// playlist only); null hides the button.
  final VoidCallback? onOptions;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  /// A row: plays the list as shown from the song at that index.
  final void Function(int index) onPlayAt;

  /// A row's "more" button: Track options (S-34) for that song.
  final void Function(Track track) onTrackOptions;

  /// Studio's sort button: opens the sort sheet.
  final VoidCallback onSort;

  /// A dragged row was dropped: from its index to its new one (counted
  /// after it left its place).
  final void Function(int from, int to) onMove;

  /// A row swiped away (or its "Remove" action): the song at that index.
  final void Function(int index) onRemove;

  /// "Try again" after the list failed to load.
  final VoidCallback onRetry;
}

/// The sizes one mode's Playlist uses (`gen/s_shared.js` `playlist`: A / B).
final class PlaylistLook {
  const PlaylistLook({
    required this.coverSize,
    required this.buttonsTop,
    required this.buttonSize,
    required this.listGap,
    required this.rowDensity,
    required this.trailing,
    required this.dockClearance,
    required this.dockHeight,
  });

  /// The cover's edge (A 140, B 120).
  final double coverSize;

  /// Space between the header and the buttons (A 20, B 14).
  final double buttonsTop;
  final OffbeatPillSize buttonSize;

  /// Space between the buttons and the songs when there is no sort row
  /// (Studio's sort row has its own, [PlaylistSortRow.spaceBelow]).
  final double listGap;

  /// The rows: sleeve size and height (A 48 / 60, B 40 / 52).
  final OffbeatRowDensity rowDensity;
  final OffbeatTrackTrailing trailing;

  /// Space between the content's end and the dock's margin (the
  /// artboard's bottom padding less the dock's 22 px margin).
  final double dockClearance;

  /// The mode's dock, edge included: the undo bar sits above it.
  final double dockHeight;
}

/// Space between the cover and the text beside it (`gap: 16px`).
const double _coverGap = OffbeatSpacing.s16;

/// Space between the title, the line under it and the details (`gap: 6px`).
const double _textGap = 6;

/// Space between Play and Shuffle (`gap: 10px`).
const double _buttonGap = 10;

/// The list's name as the screen shows it.
String playlistTitle(PlaylistSubject subject, AppLocalizations l10n) =>
    switch (subject) {
      AppPlaylistSubject(:final playlist) => playlist.name,
      LikedSongsSubject() => l10n.likedSongs,
      DailyMixSubject(:final mix) => switch (mix.kind) {
        GenreMixKind(:final genre) => l10n.homeGenreMix(genre),
        LibraryMixKind(:final number) => l10n.homeLibraryMix(number),
      },
    };

/// The line under the title (the artboard's "Made for you"): a mix's;
/// an app playlist's description; none for Liked songs.
String? playlistSubtitle(PlaylistSubject subject, AppLocalizations l10n) =>
    switch (subject) {
      AppPlaylistSubject(:final playlist) =>
        (playlist.description?.trim().isEmpty ?? true)
            ? null
            : playlist.description!.trim(),
      LikedSongsSubject() => null,
      DailyMixSubject() => l10n.playlistMadeForYou,
    };

/// "24 songs, 1 hr 32 min": the songs in the library and their length.
String playlistDetailsText(PlaylistContent content, AppLocalizations l10n) =>
    l10n.playlistDetails(
      content.items.length,
      albumLengthText(content.length, l10n),
    );

/// A sort's name ("Custom order", "A to Z", …). A smart playlist's own
/// order is its rule's sort ([ruleSort], "Newest first"; owner decision
/// 2026-12-03), not "Custom order".
String playlistSortLabel(
  PlaylistSort sort,
  AppLocalizations l10n, {
  SmartSort? ruleSort,
}) => switch (sort) {
  PlaylistSort.custom when ruleSort != null => smartSortLabel(ruleSort, l10n),
  PlaylistSort.custom => l10n.playlistSortCustom,
  PlaylistSort.alphabetical => l10n.librarySortAlphabetical,
  PlaylistSort.artist => l10n.librarySortArtist,
  PlaylistSort.album => l10n.playlistSortAlbum,
  PlaylistSort.dateAdded => l10n.librarySortDateAdded,
};

/// The Playlist screen's frame on `bg`: the top bar under the status bar,
/// [slivers], and [dockClearance] of room for the dock at the end. No glow:
/// the artboards have none behind a playlist.
class PlaylistScaffold extends StatelessWidget {
  const PlaylistScaffold({
    super.key,
    required this.onBack,
    required this.dockClearance,
    required this.slivers,
    this.onOptions,
  });

  final VoidCallback onBack;

  /// "More options" at the bar's end; null leaves it out.
  final VoidCallback? onOptions;
  final double dockClearance;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ColoredBox(
      color: c.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            sliver: SliverToBoxAdapter(
              child: OffbeatTopBar(
                onBack: onBack,
                trailing: onOptions == null
                    ? null
                    : OffbeatIconButton(
                        icon: OffbeatIcons.ellipsis,
                        semanticLabel: AppLocalizations.of(context)
                            .playlistMoreOptions,
                        color: c.text1,
                        onPressed: onOptions,
                      ),
              ),
            ),
          ),
          ...slivers,
          SliverToBoxAdapter(
            child: SizedBox(
              height: OffbeatDockGeometry.bottomOf(context) + dockClearance,
            ),
          ),
        ],
      ),
    );
  }
}

/// The Playlist screen's content, as both modes lay it out: the head, the
/// sort row when [sort] is given (Studio, not for a mix), then the songs,
/// or "No songs yet"; while the list is not there, nothing, the error
/// block, or the gone block ([goneIsMix]: a mix's words).
class PlaylistBody extends StatelessWidget {
  const PlaylistBody({
    super.key,
    required this.content,
    required this.items,
    required this.artworkOf,
    required this.actions,
    required this.look,
    required this.canReorder,
    this.chosenCover,
    this.sort,
    this.goneIsMix = false,
    this.currentTrackId,
    this.playing = false,
  });

  final AsyncValue<PlaylistContent?> content;
  final List<PlaylistItem> items;

  /// The image chosen as the cover ([playlistChosenCover]); null shows
  /// the mosaic.
  final ImageProvider? chosenCover;
  final LibraryArtworkOf artworkOf;
  final PlaylistActions actions;
  final PlaylistLook look;
  final bool canReorder;
  final PlaylistSort? sort;
  final bool goneIsMix;
  final MediaId? currentTrackId;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = content.value;
    final sort = this.sort;
    return PlaylistScaffold(
      onBack: actions.onBack,
      onOptions: value?.subject is AppPlaylistSubject
          ? actions.onOptions
          : null,
      dockClearance: look.dockClearance,
      slivers: [
        if (value != null) ...[
          SliverToBoxAdapter(
            child: PlaylistHeader(
              content: value,
              cover: playlistCoverFor(
                value,
                size: look.coverSize,
                chosen: chosenCover,
                artworkOf: artworkOf,
                l10n: l10n,
              ),
              look: look,
              actions: actions,
            ),
          ),
          SliverToBoxAdapter(
            child: sort == null
                ? SizedBox(height: look.listGap)
                : Padding(
                    padding: const EdgeInsets.only(
                      bottom: PlaylistSortRow.spaceBelow,
                    ),
                    child: PlaylistSortRow(
                      sort: sort,
                      ruleSort: value.subject.ruleSort,
                      onSort: actions.onSort,
                      onSelect: items.isEmpty ? null : actions.onSelect,
                    ),
                  ),
          ),
          if (items.isEmpty)
            SliverToBoxAdapter(
              child: PlaylistEmptyBlock(subject: value.subject),
            )
          else
            PlaylistTrackList(
              items: items,
              look: look,
              actions: actions,
              artworkOf: artworkOf,
              canReorder: canReorder,
              canRemove: value.subject.canRemove,
              removeLabel: value.subject is LikedSongsSubject
                  ? l10n.likedSongsRemove
                  : l10n.playlistRemove,
              currentTrackId: currentTrackId,
              playing: playing,
            ),
        ] else
          ...playlistStatusSlivers(context, content, actions, isMix: goneIsMix),
      ],
    );
  }
}

/// The list's cover: the chosen image when there is one, else the sleeves
/// of its first songs: four different ones as a 2 × 2 mosaic, one to three
/// as the first sleeve alone, none as the placeholder. Square, with the
/// sleeve's corners for its size.
class PlaylistCover extends StatelessWidget {
  const PlaylistCover({
    super.key,
    required this.size,
    required this.sleeves,
    this.image,
    this.semanticLabel,
    this.placeholderIcon = OffbeatIcons.listMusic,
  });

  final double size;

  /// The chosen image (S-63), or null.
  final ImageProvider? image;

  /// The sleeves of the first songs' albums, each album once, in order.
  final List<ImageProvider?> sleeves;
  final String? semanticLabel;
  final IconData placeholderIcon;

  /// Sleeves needed for the mosaic.
  static const int mosaicCount = 4;

  /// The albums whose sleeves make the cover of [tracks]: the first
  /// [mosaicCount] different ones, in order.
  static List<MediaId> mosaicAlbums(Iterable<Track> tracks) {
    final albums = <MediaId>[];
    for (final track in tracks) {
      if (albums.contains(track.albumId)) continue;
      albums.add(track.albumId);
      if (albums.length == mosaicCount) break;
    }
    return albums;
  }

  @override
  Widget build(BuildContext context) {
    final Widget picture;
    final chosen = image;
    if (chosen != null || sleeves.length < mosaicCount) {
      picture = OffbeatArtwork(
        image: chosen ?? (sleeves.isEmpty ? null : sleeves.first),
        size: size,
        placeholderIcon: placeholderIcon,
      );
    } else {
      final cell = size / 2;
      Widget at(int i) => _MosaicCell(image: sleeves[i], size: cell);
      picture = ClipRRect(
        borderRadius: BorderRadius.circular(
          OffbeatSleeveShape.radiusOf(context, size),
        ),
        child: SizedBox.square(
          dimension: size,
          child: Column(
            children: [
              Row(children: [at(0), at(1)]),
              Row(children: [at(2), at(3)]),
            ],
          ),
        ),
      );
    }
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: picture)
        : Semantics(
            image: true,
            label: label,
            child: ExcludeSemantics(child: picture),
          );
  }
}

class _MosaicCell extends StatelessWidget {
  const _MosaicCell({required this.image, required this.size});

  final ImageProvider? image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final empty = ColoredBox(
      color: c.surface3,
      child: SizedBox.square(dimension: size),
    );
    final image = this.image;
    if (image == null) return empty;
    return Image(
      image: OffbeatArtwork.thumbnailOf(
        image,
        size: size,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      ),
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          frame == null && !wasSynchronouslyLoaded ? empty : child,
      errorBuilder: (context, error, stackTrace) => empty,
    );
  }
}

/// The image chosen as [content]'s cover (S-63): its file, or null.
ImageProvider? playlistChosenCover(PlaylistContent content) {
  final subject = content.subject;
  final path = subject is AppPlaylistSubject
      ? subject.playlist.coverPath
      : null;
  return path == null ? null : FileImage(File(path));
}

/// The cover [content] shows: [chosen] (its chosen image), else the mosaic
/// of its first songs' sleeves from [artworkOf].
PlaylistCover playlistCoverFor(
  PlaylistContent content, {
  required double size,
  required ImageProvider? chosen,
  required LibraryArtworkOf artworkOf,
  required AppLocalizations l10n,
}) {
  final subject = content.subject;
  return PlaylistCover(
    size: size,
    image: chosen,
    sleeves: [
      for (final album in PlaylistCover.mosaicAlbums(content.tracks))
        artworkOf(album, large: true),
    ],
    semanticLabel: l10n.playlistCover(playlistTitle(subject, l10n)),
    placeholderIcon: subject is LikedSongsSubject
        ? OffbeatIcons.heart
        : OffbeatIcons.listMusic,
  );
}

/// The list's head: the cover beside its title, the line under it and the
/// details (bottom-aligned), then Play and Shuffle.
class PlaylistHeader extends StatelessWidget {
  const PlaylistHeader({
    super.key,
    required this.content,
    required this.cover,
    required this.look,
    required this.actions,
  });

  final PlaylistContent content;
  final Widget cover;
  final PlaylistLook look;
  final PlaylistActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final subtitle = playlistSubtitle(content.subject, l10n);
    final playable = content.items.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s8,
        OffbeatSpacing.screenMargin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              cover,
              const SizedBox(width: _coverGap),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          playlistTitle(content.subject, l10n),
                          style: OffbeatType.displayL.copyWith(color: t.text1),
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: _textGap),
                        Text(
                          subtitle,
                          style: OffbeatType.label.copyWith(color: t.text2),
                        ),
                      ],
                      const SizedBox(height: _textGap),
                      Text(
                        playlistDetailsText(content, l10n),
                        style: OffbeatType.label
                            .copyWith(
                              fontWeight: FontWeight.w400,
                              color: t.text3,
                            )
                            .withTabularFigures(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: look.buttonsTop),
          Row(
            children: [
              Expanded(child: _playButtons(l10n, playable)),
              if (actions.onAddSongs case final onAddSongs?)
                OffbeatIconButton(
                  icon: OffbeatIcons.circlePlus,
                  semanticLabel: l10n.playlistAddSongs,
                  color: t.text1,
                  onPressed: onAddSongs,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _playButtons(AppLocalizations l10n, bool playable) => Wrap(
    spacing: _buttonGap,
    runSpacing: _buttonGap,
    children: [
      OffbeatPillButton(
        label: l10n.playlistPlay,
        icon: OffbeatIcons.play,
        iconFilled: true,
        variant: OffbeatPillVariant.primary,
        size: look.buttonSize,
        onPressed: playable ? actions.onPlay : null,
      ),
      OffbeatPillButton(
        label: l10n.playlistShuffle,
        icon: OffbeatIcons.shuffle,
        size: look.buttonSize,
        onPressed: playable ? actions.onShuffle : null,
      ),
    ],
  );
}

/// Studio's sort row (`padding: 12px 8px 0 20px`): the order shown, with
/// the up-down arrows, in label type and `text-2`; it opens the sort sheet.
/// The button is 48 tall (the design's 44, owner rule), so the space above
/// it is 2 less.
class PlaylistSortRow extends StatelessWidget {
  const PlaylistSortRow({
    super.key,
    required this.sort,
    required this.onSort,
    this.ruleSort,
    this.onSelect,
  });

  final PlaylistSort sort;
  final VoidCallback onSort;

  /// A smart playlist's rule sort, named for its own order.
  final SmartSort? ruleSort;

  /// "Select" at the row's end (`list-checks`, 20 px, `text-2`; WI-046):
  /// Select mode on the songs; null hides it.
  final VoidCallback? onSelect;

  /// The design's space above the 44 px button.
  static const double spaceAbove = 12;

  /// What the 48 px target adds on each side of the drawn 44.
  static const double targetReach = (OffbeatPressable.minTarget - 44) / 2;

  /// Space between the row and the songs: the design's 2 px, less what the
  /// target reaches below the drawn button.
  static const double spaceBelow = 2 - targetReach;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final label = playlistSortLabel(sort, l10n, ruleSort: ruleSort);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        OffbeatSpacing.screenMargin,
        spaceAbove - targetReach,
        OffbeatSpacing.s8,
        0,
      ),
      child: Row(
        children: [
          Flexible(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: OffbeatPressable(
                onPressed: onSort,
                semanticLabel: l10n.playlistSortButton(label),
                excludeChildSemantics: true,
                builder: (context, states) => FocusRing(
                  visible: states.contains(WidgetState.focused),
                  child: AnimatedContainer(
                    duration: OffbeatMotion.micro,
                    constraints: const BoxConstraints(
                      minHeight: OffbeatPressable.minTarget,
                    ),
                    decoration: ShapeDecoration(
                      color: states.contains(WidgetState.pressed)
                          ? colors.pressedSurface
                          : Colors.transparent,
                      shape: const StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OffbeatIcon(
                          OffbeatIcons.arrowUpDown,
                          size: 16,
                          color: colors.tokens.text2,
                        ),
                        const SizedBox(width: OffbeatSpacing.s8),
                        Flexible(
                          child: Text(
                            label,
                            style: OffbeatType.label.copyWith(
                              color: colors.tokens.text2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (onSelect case final onSelect?)
            OffbeatIconButton(
              icon: OffbeatIcons.listChecks,
              semanticLabel: l10n.selectButton,
              iconSize: 20,
              color: colors.tokens.text2,
              onPressed: onSelect,
            ),
        ],
      ),
    );
  }
}

/// The songs as shown: sleeve rows (the current song in the accent).
///
/// - [canReorder]: a long press picks a row up and drags it to a new place
///   (a selection tick when it is picked up and dropped); the rows also
///   offer "Move up" / "Move down" to screen readers.
/// - [canRemove]: a row swiped toward the start is taken out (its "Remove"
///   action for screen readers does the same); the page offers "Undo".
class PlaylistTrackList extends StatelessWidget {
  const PlaylistTrackList({
    super.key,
    required this.items,
    required this.look,
    required this.actions,
    required this.artworkOf,
    required this.canReorder,
    required this.canRemove,
    required this.removeLabel,
    this.currentTrackId,
    this.playing = false,
  });

  final List<PlaylistItem> items;
  final PlaylistLook look;
  final PlaylistActions actions;
  final LibraryArtworkOf artworkOf;
  final bool canReorder;
  final bool canRemove;

  /// The "Remove" action's name ("Remove from playlist", "Remove from
  /// Liked songs").
  final String removeLabel;
  final MediaId? currentTrackId;
  final bool playing;

  /// The key of the row of [item]: its entry, or its song.
  static Key keyOf(PlaylistItem item) {
    final entry = item.entry;
    return entry == null
        ? ValueKey('track:${item.track.id.value}')
        : ValueKey('entry:${entry.id}');
  }

  @override
  Widget build(BuildContext context) {
    if (canReorder) {
      return SliverReorderableList(
        itemCount: items.length,
        itemBuilder: (context, i) => _row(context, i),
        onReorderStart: (_) => HapticFeedback.selectionClick(),
        onReorderEnd: (_) => HapticFeedback.selectionClick(),
        onReorderItem: actions.onMove,
        proxyDecorator: (child, index, animation) =>
            _DraggedRow(animation: animation, child: child),
      );
    }
    return SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, i) => _row(context, i),
    );
  }

  Widget _row(BuildContext context, int i) {
    final l10n = AppLocalizations.of(context);
    final item = items[i];
    final track = item.track;
    final more =
        look.trailing == OffbeatTrackTrailing.more ||
        look.trailing == OffbeatTrackTrailing.both;
    Widget row = OffbeatTrackRow(
      title: track.title,
      subtitle: displayArtist(track.artist, l10n),
      artwork: songArtwork(track, artworkOf),
      duration: track.duration,
      trailing: look.trailing,
      current: track.id == currentTrackId,
      playing: playing,
      density: look.rowDensity,
      onTap: () => actions.onPlayAt(i),
      onMore: more ? () => actions.onTrackOptions(track) : null,
    );
    row = Semantics(
      customSemanticsActions: {
        if (canReorder && i > 0)
          CustomSemanticsAction(label: l10n.playlistMoveUp): () =>
              actions.onMove(i, i - 1),
        if (canReorder && i < items.length - 1)
          CustomSemanticsAction(label: l10n.playlistMoveDown): () =>
              actions.onMove(i, i + 1),
        if (canRemove)
          CustomSemanticsAction(label: removeLabel): () => actions.onRemove(i),
      },
      child: row,
    );
    if (canRemove) {
      row = Dismissible(
        key: ValueKey('remove:${keyOf(item)}'),
        direction: DismissDirection.endToStart,
        background: const _RemoveBackground(),
        onDismissed: (_) => actions.onRemove(i),
        child: row,
      );
    }
    if (canReorder) {
      row = ReorderableDelayedDragStartListener(index: i, child: row);
    }
    return KeyedSubtree(key: keyOf(item), child: row);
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

/// A row while it is dragged: on `surface-2`, with the floating shadow in
/// the light theme.
class _DraggedRow extends StatelessWidget {
  const _DraggedRow({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    final light = theme.brightness == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface2,
        boxShadow: light ? OffbeatElevation.lightFloatingShadow : null,
      ),
      child: child,
    );
  }
}

/// What shows in place of the songs when there are none: "No songs yet"
/// (with how to add some, for an app playlist that is not smart) or "No
/// liked songs yet".
class PlaylistEmptyBlock extends StatelessWidget {
  const PlaylistEmptyBlock({super.key, required this.subject});

  final PlaylistSubject subject;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body) = switch (subject) {
      LikedSongsSubject() => (
        l10n.likedSongsEmptyTitle,
        l10n.likedSongsEmptyBody,
      ),
      AppPlaylistSubject(:final playlist) when playlist.isSmart => (
        l10n.playlistEmptyTitle,
        l10n.smartPlaylistEmptyBody,
      ),
      _ => (l10n.playlistEmptyTitle, l10n.playlistEmptyBody),
    };
    return OffbeatEmptyState(title: title, body: body);
  }
}

/// [collectionStatusSlivers] for a playlist: a mix not among today's has
/// its own words.
List<Widget> playlistStatusSlivers(
  BuildContext context,
  AsyncValue<PlaylistContent?> content,
  PlaylistActions actions, {
  required bool isMix,
}) {
  final l10n = AppLocalizations.of(context);
  return collectionStatusSlivers(
    context,
    content,
    goneTitle: isMix ? l10n.mixGoneTitle : l10n.playlistGoneTitle,
    goneBody: isMix ? l10n.mixGoneBody : l10n.playlistGoneBody,
    onRetry: actions.onRetry,
  );
}

/// The bar that offers to undo a removal: [message] and "Undo" on
/// `surface-3` with the card's corners (the floating shadow in the light
/// theme), the screen margin from the sides.
class PlaylistUndoBar extends StatelessWidget {
  const PlaylistUndoBar({
    super.key,
    required this.message,
    required this.onUndo,
  });

  final String message;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface3,
          borderRadius: BorderRadius.circular(OffbeatRadii.card),
          boxShadow: theme.brightness == Brightness.light
              ? OffbeatElevation.lightFloatingShadow
              : null,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: OffbeatSpacing.s16,
            end: OffbeatSpacing.s4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: OffbeatSpacing.s12,
                  ),
                  child: Text(
                    message,
                    style: OffbeatType.body.copyWith(color: c.text1),
                  ),
                ),
              ),
              OffbeatLinkButton(label: l10n.playlistUndo, onPressed: onUndo),
            ],
          ),
        ),
      ),
    );
  }
}

/// Studio's sort sheet for a playlist: "Sort by" and the orders the list
/// offers; the one shown carries a check in `text-1` (no accent here,
/// design-direction.md §2.2), as the Library's sort sheet.
class PlaylistSortSheet extends StatelessWidget {
  const PlaylistSortSheet({
    super.key,
    required this.sorts,
    required this.sort,
    required this.onSort,
    this.ruleSort,
  });

  final List<PlaylistSort> sorts;
  final PlaylistSort sort;
  final ValueChanged<PlaylistSort> onSort;

  /// A smart playlist's rule sort, named for its own order.
  final SmartSort? ruleSort;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    return OffbeatSheet(
      semanticLabel: l10n.librarySortTitle,
      header: Padding(
        padding: LibrarySortSheet.headerPadding,
        child: Semantics(
          header: true,
          child: Text(
            l10n.librarySortTitle,
            style: OffbeatType.title.copyWith(color: c.text1),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in sorts)
            LibrarySheetItem(
              label: playlistSortLabel(option, l10n, ruleSort: ruleSort),
              selected: option == sort,
              onPressed: () => onSort(option),
              trailing: option == sort
                  ? OffbeatIcon(
                      OffbeatIcons.check,
                      size: LibrarySheetItem.iconSize,
                      color: c.text1,
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

/// An app playlist's options ("More options" in its top bar): the playlist
/// as the Library's options sheet shows an item (48 px cover, name, songs,
/// Close), then [items].
class PlaylistOptionsSheet extends StatelessWidget {
  const PlaylistOptionsSheet({
    super.key,
    required this.content,
    required this.cover,
    required this.items,
    required this.onClose,
  });

  final PlaylistContent content;
  final Widget cover;
  final List<Widget> items;
  final VoidCallback onClose;

  static const double coverSize = 48;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    const inset = OffbeatListRow.targetInset;
    return OffbeatSheet(
      semanticLabel: l10n.playlistOptionsTitle,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(
          OffbeatSpacing.screenMargin,
          6 - inset,
          OffbeatSpacing.s12 - inset,
          14 - inset,
        ),
        child: Row(
          children: [
            cover,
            const SizedBox(width: OffbeatSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlistTitle(content.subject, l10n),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: OffbeatType.bodyL.copyWith(color: c.text1),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    playlistDetailsText(content, l10n),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: OffbeatType.label.copyWith(
                      fontWeight: FontWeight.w400,
                      color: c.text2,
                    ),
                  ),
                ],
              ),
            ),
            OffbeatIconButton(
              icon: OffbeatIcons.x,
              semanticLabel: l10n.libraryClose,
              iconSize: 20,
              color: c.text2,
              onPressed: onClose,
            ),
          ],
        ),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: items),
    );
  }
}
