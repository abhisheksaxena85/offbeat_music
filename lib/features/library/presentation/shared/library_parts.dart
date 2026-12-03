import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/chips.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/notice_bar.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/components/sleeves/sample_sleeves.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/library_sort.dart';
import '../../domain/media_id.dart';
import '../../domain/pin.dart';
import '../../domain/playlist_summary.dart';
import '../../domain/track.dart';
import 'library_access_controller.dart';
import 'library_controller.dart';
import 'display_names.dart';
import '../../../../design/theme/sleeve_shape.dart';
import 'song_artwork.dart';

// What both modes' Library draw (S-13; WI-033): the heading row, the type
// chips, the Pinned row, the rows or tiles of the shown list, the
// long-press that pins, and the sort and options sheets. The layouts
// (`simple/`, `studio/`) choose sizes and which tools show; the wiring is
// `library_page.dart`.

/// An album's artwork from the cache, or null while the cache is not ready.
/// [large] for tiles (108 px and up), small for rows.
typedef LibraryArtworkOf = ImageProvider? Function(
  MediaId albumId, {
  bool large,
});

/// The cover of "Liked songs" (the design's `liked` sleeve, as on Home).
const ImageProvider likedSongsCover = SampleSleeve('liked');

/// What the Library's taps do; [LibraryPage] fills it.
final class LibraryActions {
  const LibraryActions({
    required this.onShowList,
    required this.onOpenFolders,
    required this.onNewPlaylist,
    required this.onSort,
    required this.onToggleLayout,
    required this.onOpen,
    required this.onOptions,
    required this.onTogglePin,
    required this.onPlaySong,
    required this.onTrackOptions,
    required this.onRetry,
    required this.onAllowAccess,
    required this.onOpenSettings,
    required this.onScan,
    this.onSelectSongs,
    this.onNewSmartPlaylist,
  });

  /// Studio's "New smart playlist" on the Playlists list (S-52, WI-047);
  /// null: none (Simple; S-52 is Studio only).
  final VoidCallback? onNewSmartPlaylist;

  /// Studio's Select mode on the Songs list (S-75, WI-046): the heading's
  /// "Select" (no song) or a song row's long-press (that song selected);
  /// null: no Select mode (Simple).
  final ValueChanged<Track?>? onSelectSongs;

  /// A type chip tapped.
  final ValueChanged<LibraryList> onShowList;

  /// Studio's Folders chip (S-24).
  final VoidCallback onOpenFolders;

  /// The + button (S-63).
  final VoidCallback onNewPlaylist;

  /// Studio's sort button: the sort sheet.
  final VoidCallback onSort;

  /// Studio's grid button.
  final VoidCallback onToggleLayout;

  /// Opens a playlist, "Liked songs", an album or an artist.
  final ValueChanged<PinTarget> onOpen;

  /// A row's "More options": the item's options sheet (Pin / Unpin).
  final ValueChanged<LibraryEntry> onOptions;

  /// A long-press, or the screen reader's Pin / Unpin action.
  final ValueChanged<LibraryEntry> onTogglePin;

  /// A song row: plays the Songs list as shown from that song.
  final void Function(List<Track> songs, Track track) onPlaySong;

  /// A song row's "More options" (S-34).
  final ValueChanged<Track> onTrackOptions;

  /// "Try again" after the Library failed to load.
  final VoidCallback onRetry;

  /// The empty Library's actions (S-72): ask for access, open the app's
  /// settings after a refusal, scan the phone again.
  final VoidCallback onAllowAccess;
  final VoidCallback onOpenSettings;
  final VoidCallback onScan;
}

/// A playlist, "Liked songs", album or artist as the Library shows it: in
/// the Pinned row, as a row, or as a grid tile.
final class LibraryEntry {
  const LibraryEntry({
    required this.target,
    required this.title,
    required this.subtitle,
    required this.artwork,
    required this.pinned,
    this.round = false,
  });

  /// What it opens, and what Pin / Unpin act on.
  final PinTarget target;
  final String title;
  final String subtitle;
  final ImageProvider? artwork;

  /// Whether it is in the Pinned row now.
  final bool pinned;

  /// An artist: round artwork.
  final bool round;
}

LibraryEntry _playlistEntry(
  PlaylistSummary summary,
  AppLocalizations l10n,
  LibraryContent content,
) {
  final count = summary.trackCount;
  final target = PlaylistPin(summary.playlist.id);
  // A smart playlist is marked "Smart playlist" in place of a song count
  // (WI-033); its songs come from its rules (WI-047).
  return LibraryEntry(
    target: target,
    title: summary.playlist.name,
    subtitle: count == null
        ? l10n.librarySmartPlaylist
        : l10n.libraryPlaylistSongs(count),
    artwork: null,
    pinned: content.isPinned(target),
  );
}

/// The Pinned row's entries, oldest pin first (I-10).
List<LibraryEntry> pinnedEntries(
  LibraryContent content,
  AppLocalizations l10n,
  LibraryArtworkOf artworkOf,
) => [
  for (final item in content.pinned)
    switch (item) {
      PinnedLikedSongs(:final trackCount) => LibraryEntry(
        target: item.target,
        title: l10n.likedSongs,
        subtitle: l10n.libraryPlaylistSongs(trackCount),
        artwork: likedSongsCover,
        pinned: true,
      ),
      PinnedAlbum(:final album) => LibraryEntry(
        target: item.target,
        title: album.title,
        subtitle: l10n.libraryAlbumBy(displayArtist(album.artist, l10n)),
        artwork: artworkOf(album.id, large: true),
        pinned: true,
      ),
      PinnedArtist(:final artist) => LibraryEntry(
        target: item.target,
        title: displayArtist(artist.name, l10n),
        subtitle: l10n.libraryArtistSongs(artist.trackCount),
        artwork: null,
        pinned: true,
        round: true,
      ),
      PinnedPlaylist(:final playlist) => _playlistEntry(
        playlist,
        l10n,
        content,
      ),
    },
];

/// The shown list's entries, or null for Songs (drawn as track rows).
/// [large] artwork for grid tiles.
List<LibraryEntry>? listEntries(
  LibraryContent content,
  AppLocalizations l10n,
  LibraryArtworkOf artworkOf, {
  bool large = false,
}) => switch (content.items) {
  LibraryPlaylistItems(:final playlists, :final likedSongs) => [
    if (likedSongs != null)
      LibraryEntry(
        target: const LikedSongsPin(),
        title: l10n.likedSongs,
        subtitle: l10n.libraryPlaylistSongs(likedSongs),
        artwork: likedSongsCover,
        pinned: false,
      ),
    for (final summary in playlists) _playlistEntry(summary, l10n, content),
  ],
  LibraryAlbumItems(:final albums) => [
    for (final album in albums)
      LibraryEntry(
        target: AlbumPin(album.id),
        title: album.title,
        subtitle: l10n.libraryAlbumBy(displayArtist(album.artist, l10n)),
        artwork: artworkOf(album.id, large: large),
        pinned: content.isPinned(AlbumPin(album.id)),
      ),
  ],
  LibraryArtistItems(:final artists) => [
    for (final artist in artists)
      LibraryEntry(
        target: ArtistPin(artist.id),
        title: displayArtist(artist.name, l10n),
        subtitle: l10n.libraryArtistSongs(artist.trackCount),
        artwork: null,
        pinned: content.isPinned(ArtistPin(artist.id)),
        round: true,
      ),
  ],
  LibrarySongItems() => null,
};

/// The name of a type chip.
String libraryChipLabel(LibraryChip chip, AppLocalizations l10n) =>
    switch (chip) {
      LibraryChip.playlists => l10n.libraryPlaylists,
      LibraryChip.albums => l10n.libraryAlbums,
      LibraryChip.artists => l10n.libraryArtists,
      LibraryChip.songs => l10n.librarySongs,
      LibraryChip.folders => l10n.libraryFolders,
    };

/// The name of an order in the sort sheet.
String librarySortLabel(LibrarySort sort, AppLocalizations l10n) =>
    switch (sort) {
      LibrarySort.recent => l10n.librarySortRecent,
      LibrarySort.alphabetical => l10n.librarySortAlphabetical,
      LibrarySort.artist => l10n.librarySortArtist,
      LibrarySort.dateAdded => l10n.librarySortDateAdded,
    };

/// The heading row (`padding: 8px 8px 12px 20px` in Simple, `4px 8px 4px
/// 20px` in Studio): "Library" and the [tools] (44 px buttons drawn in
/// 48 px targets, so the padding shrinks by the difference to keep the
/// circles where drawn).
class LibraryHeading extends StatelessWidget {
  const LibraryHeading({
    super.key,
    required this.style,
    required this.padding,
    required this.tools,
  });

  /// display-l (Simple) or display-m (Studio).
  final TextStyle style;

  /// As drawn, for 44 px buttons.
  final EdgeInsets padding;
  final List<Widget> tools;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    const inset = OffbeatListRow.targetInset;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left,
        padding.top - inset,
        padding.right - inset,
        padding.bottom - inset,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                AppLocalizations.of(context).libraryTitle,
                style: style.copyWith(color: c.text1),
              ),
            ),
          ),
          ...tools,
        ],
      ),
    );
  }
}

/// The type chips of [mode]: the shown list's chip selected; Folders opens
/// S-24.
class LibraryChips extends StatelessWidget {
  const LibraryChips({
    super.key,
    required this.chips,
    required this.list,
    required this.actions,
  });

  final List<LibraryChip> chips;
  final LibraryList list;
  final LibraryActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OffbeatChipRow(
      chips: [
        for (final chip in chips)
          if (chip.list case final chipList?)
            OffbeatChip(
              label: libraryChipLabel(chip, l10n),
              selected: chipList == list,
              onPressed: () => actions.onShowList(chipList),
            )
          else
            // A link to another screen, not a choice (no selected state).
            OffbeatChip(
              label: libraryChipLabel(chip, l10n),
              onPressed: actions.onOpenFolders,
            ),
      ],
    );
  }
}

/// "Pinned" with its pin icon (16 px, `text-2`, 6 apart), [top] below the
/// chips and 10 above the tiles.
class LibraryPinnedHeading extends StatelessWidget {
  const LibraryPinnedHeading({super.key, required this.top});

  final double top;

  static const double iconSize = 16;
  static const double gap = 6;
  static const double bottom = 10;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        top,
        OffbeatSpacing.screenMargin,
        bottom,
      ),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            OffbeatIcon(OffbeatIcons.pin, size: iconSize, color: c.text2),
            const SizedBox(width: gap),
            Flexible(
              child: Text(
                AppLocalizations.of(context).libraryPinned,
                style: OffbeatType.label.copyWith(color: c.text2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Long-press pins or unpins [entry] (I-10): the platform's long-press
/// feedback, then [onToggle]. Screen readers get the same as a "Pin" or
/// "Unpin" action.
class LibraryPinGesture extends StatelessWidget {
  const LibraryPinGesture({
    super.key,
    required this.entry,
    required this.onToggle,
    required this.child,
  });

  final LibraryEntry entry;
  final ValueChanged<LibraryEntry> onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void toggle() => onToggle(entry);
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(
          label: entry.pinned ? l10n.libraryUnpin : l10n.libraryPin,
        ): toggle,
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        onLongPress: () {
          Feedback.forLongPress(context);
          toggle();
        },
        child: child,
      ),
    );
  }
}

/// A sleeve (or an artist's circle) as wide as its column, with the title
/// (label at 600, `text-1`, 6 below) and an optional sub-line (label at 400,
/// `text-2`): the Pinned row's tiles (`K` pin: 108 px at 390 wide) and
/// Studio's grid.
class LibraryTile extends StatelessWidget {
  const LibraryTile({
    super.key,
    required this.entry,
    required this.onOpen,
    this.showSubtitle = false,
  });

  final LibraryEntry entry;
  final VoidCallback onOpen;
  final bool showSubtitle;

  static const double gap = 6;
  static const double lineGap = 1;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final large =
        MediaQuery.textScalerOf(context).scale(1) >
        OffbeatListRow.twoLineTextScale;
    final shape = entry.round
        ? OffbeatArtworkShape.circle
        : OffbeatArtworkShape.sleeve;
    return OffbeatPressable(
      onPressed: onOpen,
      isLink: true,
      builder: (context, states) => LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth;
          final radius = OffbeatArtwork.borderRadiusFor(
            size,
            shape,
            scale: OffbeatSleeveShape.scaleOf(context),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FocusRing(
                visible: states.contains(WidgetState.focused),
                radius: radius.topLeft.x,
                child: Stack(
                  children: [
                    OffbeatArtwork(
                      image: entry.artwork,
                      size: size,
                      shape: shape,
                    ),
                    Positioned.fill(
                      child: AnimatedOpacity(
                        duration: OffbeatMotion.micro,
                        opacity: states.contains(WidgetState.pressed) ? 1 : 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.text1.withValues(
                              alpha: ControlColors.pressedOverlayOpacity,
                            ),
                            borderRadius: radius,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: gap),
              Text(
                entry.title,
                maxLines: large ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: OffbeatType.label.copyWith(color: c.text1),
              ),
              if (showSubtitle) ...[
                const SizedBox(height: lineGap),
                Text(
                  entry.subtitle,
                  maxLines: large ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: c.text2,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Three tiles a row (`grid-template-columns: repeat(3, 1fr)`, gap 13), the
/// screen margin at both sides; [rowGap] between rows.
class LibraryTileRow extends StatelessWidget {
  const LibraryTileRow({super.key, required this.tiles});

  /// Up to [columns] tiles; a short last row keeps the column widths.
  final List<Widget> tiles;

  static const int columns = 3;
  static const double gap = 13;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            Expanded(child: i < tiles.length ? tiles[i] : const SizedBox()),
          ],
        ],
      ),
    );
  }
}

/// [entries] as rows of [LibraryTileRow.columns] tiles, lazily, each tile
/// opening its entry and pinned by a long-press.
Widget libraryTileGrid(
  List<LibraryEntry> entries,
  LibraryActions actions, {
  required bool showSubtitle,
  double rowGap = OffbeatSpacing.s16,
}) {
  const columns = LibraryTileRow.columns;
  final rows = (entries.length + columns - 1) ~/ columns;
  return SliverList.builder(
    itemCount: rows,
    itemBuilder: (context, row) => Padding(
      padding: EdgeInsets.only(top: row == 0 ? 0 : rowGap),
      child: LibraryTileRow(
        tiles: [
          for (final entry in entries.skip(row * columns).take(columns))
            LibraryPinGesture(
              entry: entry,
              onToggle: actions.onTogglePin,
              child: LibraryTile(
                entry: entry,
                showSubtitle: showSubtitle,
                onOpen: () => actions.onOpen(entry.target),
              ),
            ),
        ],
      ),
    ),
  );
}

/// [entries] as list rows (`K.row`: sleeve, title, sub-line, "More
/// options"), lazily; a long-press pins.
Widget libraryEntryRows(
  List<LibraryEntry> entries,
  LibraryActions actions,
  OffbeatRowDensity density,
) => SliverList.builder(
  itemCount: entries.length,
  itemBuilder: (context, i) {
    final entry = entries[i];
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    return LibraryPinGesture(
      entry: entry,
      onToggle: actions.onTogglePin,
      child: OffbeatListRow(
        title: entry.title,
        subtitle: entry.subtitle,
        lead: OffbeatArtwork(
          image: entry.artwork,
          size: density.sleeveSize,
          shape: entry.round
              ? OffbeatArtworkShape.circle
              : OffbeatArtworkShape.sleeve,
        ),
        density: density,
        onTap: () => actions.onOpen(entry.target),
        trailing: OffbeatIconButton(
          icon: OffbeatIcons.ellipsis,
          semanticLabel: l10n.trackMoreOptions(entry.title),
          iconSize: OffbeatTrackRow.moreIconSize,
          color: c.text2,
          onPressed: () => actions.onOptions(entry),
        ),
      ),
    );
  },
);

/// The Songs list as track rows, lazily: a tap plays the list from that
/// song. [lengths]: Studio shows each song's length before "More options".
/// With [LibraryActions.onSelectSongs] a long-press opens Select mode with
/// that song selected (screen readers: the row's "Select" action).
Widget librarySongRows(
  List<Track> songs,
  LibraryActions actions,
  LibraryArtworkOf artworkOf, {
  required OffbeatRowDensity density,
  required bool lengths,
  required MediaId? currentTrackId,
  required bool playing,
}) => SliverList.builder(
  itemCount: songs.length,
  itemBuilder: (context, i) {
    final track = songs[i];
    final row = OffbeatTrackRow(
      title: track.title,
      subtitle: displayArtist(track.artist, AppLocalizations.of(context)),
      artwork: songArtwork(track, artworkOf),
      duration: track.duration,
      trailing: lengths ? OffbeatTrackTrailing.both : OffbeatTrackTrailing.more,
      current: track.id == currentTrackId,
      playing: playing,
      density: density,
      onTap: () => actions.onPlaySong(songs, track),
      onMore: () => actions.onTrackOptions(track),
    );
    final select = actions.onSelectSongs;
    if (select == null) return row;
    void open() => select(track);
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(
          label: AppLocalizations.of(context).selectLongPressAction,
        ): open,
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        onLongPress: () {
          Feedback.forLongPress(context);
          open();
        },
        child: row,
      ),
    );
  },
);

/// Songs as grid tiles (Studio's grid): a tap plays, as a row does.
Widget librarySongTiles(
  List<Track> songs,
  LibraryActions actions,
  LibraryArtworkOf artworkOf,
) {
  const columns = LibraryTileRow.columns;
  final rows = (songs.length + columns - 1) ~/ columns;
  return SliverList.builder(
    itemCount: rows,
    itemBuilder: (context, row) => Padding(
      padding: EdgeInsets.only(top: row == 0 ? 0 : OffbeatSpacing.s16),
      child: LibraryTileRow(
        tiles: [
          for (final track in songs.skip(row * columns).take(columns))
            LibraryTile(
              entry: LibraryEntry(
                target: AlbumPin(track.albumId),
                title: track.title,
                subtitle: displayArtist(
                  track.artist,
                  AppLocalizations.of(context),
                ),
                artwork: artworkOf(track.albumId, large: true),
                pinned: false,
              ),
              showSubtitle: true,
              onOpen: () => actions.onPlaySong(songs, track),
            ),
        ],
      ),
    ),
  );
}

/// The Library could not be read: the error block with "Try again".
class LibraryErrorBlock extends StatelessWidget {
  const LibraryErrorBlock({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OffbeatEmptyState.error(
      title: l10n.errorStateTitle,
      body: l10n.errorStateBody,
      actions: [
        OffbeatPillButton(
          label: l10n.errorStateRetry,
          onPressed: onRetry,
          variant: OffbeatPillVariant.primary,
        ),
      ],
    );
  }
}

/// The empty Library (S-72 `A-S72-EmptyLibrary`, `B-S72-EmptyLibrary`)
/// on Android, under the heading and chips: the ghost sleeves, a heading,
/// what to do, and one action for [step] (WI-033 scope):
///
/// - [LibraryAccessStep.ready]: "Nothing here yet", S-72's line, "Scan this
///   phone" (while [LibraryAccessStep.scanning]: "Scanning this phone…",
///   not tappable);
/// - [LibraryAccessStep.noAccess]: "Nothing here yet", why the songs are
///   missing, "Allow access";
/// - [LibraryAccessStep.refused]: "No access to your music", where to
///   allow it, "Open settings";
/// - [LibraryAccessStep.checking]: the heading and S-72's line, no action
///   yet.
///
/// The artboards' second button, "Find something to play", is left out:
/// with nothing in the library, Search finds nothing (one action, WI-033).
class LibraryEmptyBlock extends StatelessWidget {
  const LibraryEmptyBlock({
    super.key,
    required this.step,
    required this.actions,
  });

  final LibraryAccessStep step;
  final LibraryActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body) = switch (step) {
      LibraryAccessStep.refused => (
        l10n.musicAccessDeniedTitle,
        l10n.musicAccessDeniedBody,
      ),
      LibraryAccessStep.noAccess => (
        l10n.emptyLibraryTitle,
        l10n.libraryEmptyNoAccessBody,
      ),
      LibraryAccessStep.checking ||
      LibraryAccessStep.ready ||
      LibraryAccessStep.scanning => (
        l10n.emptyLibraryTitle,
        l10n.emptyLibraryBody,
      ),
    };
    final action = switch (step) {
      LibraryAccessStep.checking => null,
      LibraryAccessStep.noAccess => OffbeatPillButton(
        label: l10n.musicAccessAllow,
        onPressed: actions.onAllowAccess,
        variant: OffbeatPillVariant.primary,
      ),
      LibraryAccessStep.refused => OffbeatPillButton(
        label: l10n.musicAccessOpenSettings,
        onPressed: actions.onOpenSettings,
        variant: OffbeatPillVariant.primary,
      ),
      LibraryAccessStep.ready => OffbeatPillButton(
        label: l10n.emptyLibraryScan,
        icon: OffbeatIcons.folderOpen,
        onPressed: actions.onScan,
        variant: OffbeatPillVariant.primary,
      ),
      LibraryAccessStep.scanning => OffbeatPillButton(
        label: l10n.libraryScanning,
        icon: OffbeatIcons.folderOpen,
        onPressed: null,
        variant: OffbeatPillVariant.primary,
      ),
    };
    return OffbeatEmptyState(title: title, body: body, actions: [?action]);
  }
}

/// What the banner over a library with songs tells (WI-052 error states).
enum LibraryNotice {
  /// Access to the phone's music was taken away: the stored songs stay,
  /// "Allow access" asks again.
  accessLost,

  /// Asked again and refused: "Open settings".
  accessRefused,

  /// Album artwork could not be stored (storage full): "Try again" scans
  /// again.
  artworkNotSaved,
}

/// The banner for [notice] at the top of the Library, with its action.
class LibraryNoticeBanner extends StatelessWidget {
  const LibraryNoticeBanner({
    super.key,
    required this.notice,
    required this.actions,
  });

  final LibraryNotice notice;
  final LibraryActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (message, label, action) = switch (notice) {
      LibraryNotice.accessLost => (
        l10n.libraryAccessLostBanner,
        l10n.musicAccessAllow,
        actions.onAllowAccess,
      ),
      LibraryNotice.accessRefused => (
        l10n.libraryAccessLostBanner,
        l10n.musicAccessOpenSettings,
        actions.onOpenSettings,
      ),
      LibraryNotice.artworkNotSaved => (
        l10n.libraryArtworkNotSavedBanner,
        l10n.errorStateRetry,
        actions.onScan,
      ),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s8,
        OffbeatSpacing.screenMargin,
        0,
      ),
      child: OffbeatNoticeBar(
        message: message,
        actionLabel: label,
        onAction: action,
      ),
    );
  }
}

/// A sheet item (`K` Track options `item`): 52 px tall, a 22 px icon in
/// `text-2` 16 before the label (body-l, `text-1`), the screen margin at
/// both ends; [trailing] at the end.
class LibrarySheetItem extends StatelessWidget {
  const LibrarySheetItem({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailing,
    this.selected,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Widget? trailing;

  /// For a choice among several (the sort sheet).
  final bool? selected;

  static const double height = 52;
  static const double iconSize = 22;
  static const double iconGap = 16;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return OffbeatPressable(
      onPressed: onPressed,
      selected: selected,
      inMutuallyExclusiveGroup: selected != null,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (context, states) => AnimatedContainer(
        duration: OffbeatMotion.micro,
        constraints: const BoxConstraints(minHeight: height),
        color: states.contains(WidgetState.pressed)
            ? ControlColors.of(context).pressedSurface
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: OffbeatSpacing.screenMargin,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              OffbeatIcon(icon!, size: iconSize, color: c.text2),
              const SizedBox(width: iconGap),
            ],
            Expanded(
              child: Text(
                label,
                style: OffbeatType.bodyL.copyWith(color: c.text1),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Studio's sort sheet: "Sort by" (title type, `padding: 4px 20px 14px`)
/// and the orders [list] offers; the picked one carries a check in
/// `text-1` (the accent is not allowed here, design-direction.md §2.2).
class LibrarySortSheet extends StatelessWidget {
  const LibrarySortSheet({
    super.key,
    required this.list,
    required this.sort,
    required this.onSort,
  });

  final LibraryList list;
  final LibrarySort sort;
  final ValueChanged<LibrarySort> onSort;

  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s4,
    OffbeatSpacing.screenMargin,
    14,
  );

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    return OffbeatSheet(
      semanticLabel: l10n.librarySortTitle,
      header: Padding(
        padding: headerPadding,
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
          for (final option in list.sorts)
            LibrarySheetItem(
              label: librarySortLabel(option, l10n),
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

/// The head of an options sheet, as Track options shows its track (48 px
/// sleeve, or circle for an artist; title, sub-line, Close; `padding: 6px
/// 12px 14px 20px`): the Library's entry sheet and WI-039's album and
/// artist options.
class LibraryOptionsHeader extends StatelessWidget {
  const LibraryOptionsHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.artwork,
    required this.onClose,
    this.round = false,
  });

  final String title;
  final String subtitle;
  final ImageProvider? artwork;
  final VoidCallback onClose;

  /// An artist: the picture is a circle.
  final bool round;

  static const double sleeveSize = 48;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    const inset = OffbeatListRow.targetInset;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        6 - inset,
        OffbeatSpacing.s12 - inset,
        14 - inset,
      ),
      child: Row(
        children: [
          OffbeatArtwork(
            image: artwork,
            size: sleeveSize,
            shape: round
                ? OffbeatArtworkShape.circle
                : OffbeatArtworkShape.sleeve,
          ),
          const SizedBox(width: OffbeatSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.bodyL.copyWith(color: c.text1),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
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
    );
  }
}

/// A row's options (its "More options"): the item ([LibraryOptionsHeader]),
/// then Pin or Unpin.
class LibraryEntrySheet extends StatelessWidget {
  const LibraryEntrySheet({
    super.key,
    required this.entry,
    required this.onTogglePin,
    required this.onClose,
  });

  final LibraryEntry entry;
  final VoidCallback onTogglePin;
  final VoidCallback onClose;

  static const double sleeveSize = LibraryOptionsHeader.sleeveSize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OffbeatSheet(
      semanticLabel: l10n.libraryOptions,
      header: LibraryOptionsHeader(
        title: entry.title,
        subtitle: entry.subtitle,
        artwork: entry.artwork,
        round: entry.round,
        onClose: onClose,
      ),
      child: LibrarySheetItem(
        label: entry.pinned ? l10n.libraryUnpin : l10n.libraryPin,
        icon: OffbeatIcons.pin,
        onPressed: onTogglePin,
      ),
    );
  }
}

/// Opens [sheet] above the shell (it covers the dock) on the theme's scrim.
/// With reduce motion it appears without sliding.
Future<void> showLibrarySheet(BuildContext context, WidgetBuilder sheet) {
  final c = Theme.of(context).extension<OffbeatColors>()!;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: c.scrim,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: sheet,
  );
}

/// Reads [message] out after a long-press changed a pin.
void announceLibrary(BuildContext context, String message) {
  SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );
}

/// What differs between Simple's and Studio's Library below the chips
/// (`A-S13-Library`, `B-S13-Library`).
final class LibraryLook {
  const LibraryLook({
    required this.density,
    required this.pinnedTop,
    required this.listGap,
    required this.songLengths,
  });

  /// Row height and sleeve size.
  final OffbeatRowDensity density;

  /// Space between the chips and "Pinned".
  final double pinnedTop;

  /// Space between the Pinned tiles (or the chips) and the list.
  final double listGap;

  /// Song rows show their length (Studio).
  final bool songLengths;
}

/// The Library below the chips, as slivers: nothing while it loads; the
/// error block; the empty-library block for [emptyStep] when the library
/// has no songs and no playlists; otherwise the [notice] banner (WI-052),
/// the Pinned row (left out when nothing is pinned)
/// and the shown list as rows, or as tiles when [LibraryContent.layout] is
/// the grid.
List<Widget> libraryBodySlivers(
  BuildContext context, {
  required LibraryContent? content,
  required bool failed,
  required LibraryLook look,
  required LibraryArtworkOf artworkOf,
  required LibraryActions actions,
  required MediaId? currentTrackId,
  required bool playing,
  LibraryAccessStep emptyStep = LibraryAccessStep.checking,
  LibraryNotice? notice,
}) {
  if (failed) {
    return [
      SliverToBoxAdapter(child: LibraryErrorBlock(onRetry: actions.onRetry)),
    ];
  }
  if (content == null) return const [];
  if (content.libraryIsEmpty) {
    return [
      SliverToBoxAdapter(
        child: LibraryEmptyBlock(step: emptyStep, actions: actions),
      ),
    ];
  }
  final l10n = AppLocalizations.of(context);
  final grid = content.layout == LibraryLayout.grid;
  final pins = pinnedEntries(content, l10n, artworkOf);
  final entries = listEntries(content, l10n, artworkOf, large: grid);
  return [
    if (notice != null)
      SliverToBoxAdapter(
        child: LibraryNoticeBanner(notice: notice, actions: actions),
      ),
    if (pins.isNotEmpty) ...[
      SliverToBoxAdapter(child: LibraryPinnedHeading(top: look.pinnedTop)),
      libraryTileGrid(pins, actions, showSubtitle: false),
    ],
    SliverToBoxAdapter(child: SizedBox(height: look.listGap)),
    switch ((entries, content.items)) {
      (final entries?, _) when grid => libraryTileGrid(
        entries,
        actions,
        showSubtitle: true,
      ),
      (final entries?, _) => libraryEntryRows(entries, actions, look.density),
      (null, LibrarySongItems(:final songs)) when grid => librarySongTiles(
        songs,
        actions,
        artworkOf,
      ),
      (null, LibrarySongItems(:final songs)) => librarySongRows(
        songs,
        actions,
        artworkOf,
        density: look.density,
        lengths: look.songLengths,
        currentTrackId: currentTrackId,
        playing: playing,
      ),
      (null, _) => const SliverToBoxAdapter(child: SizedBox.shrink()),
    },
  ];
}
