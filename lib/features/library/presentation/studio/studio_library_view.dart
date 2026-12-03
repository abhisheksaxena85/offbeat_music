import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/domain/settings_values.dart';
import '../../domain/library_sort.dart';
import '../../domain/media_id.dart';
import '../shared/library_access_controller.dart';
import '../shared/library_controller.dart';
import '../shared/library_parts.dart';

/// Studio's Library (S-13 `B-S13-Library`), WI-033: "Library" in
/// display-m with Sort, Show as grid, Select (on the Songs list: Select
/// mode, S-75 / WI-046) and the + button, the type chips
/// with Folders (opens S-24; the Downloads chip is left out, ADR-008),
/// "Pinned", then the list in Studio's density (52 px rows, 40 px sleeves,
/// songs with their length) or, with the grid on, three tiles a row.
/// Given its content ([LibraryPage] feeds it; tests and the comparison
/// screenshots build it with fictional data).
class StudioLibraryView extends StatelessWidget {
  const StudioLibraryView({
    super.key,
    required this.list,
    required this.content,
    required this.failed,
    required this.artworkOf,
    required this.actions,
    this.layout = LibraryLayout.list,
    this.currentTrackId,
    this.playing = false,
    this.emptyStep = LibraryAccessStep.checking,
    this.notice,
  });

  /// The selected chip's list (known before the content loads).
  final LibraryList list;

  /// Null while the Library loads.
  final LibraryContent? content;
  final bool failed;
  final LibraryArtworkOf artworkOf;
  final LibraryActions actions;

  /// The grid button's state (known before the content loads).
  final LibraryLayout layout;
  final MediaId? currentTrackId;
  final bool playing;

  /// Access to the phone's music, for the empty Library (S-72).
  final LibraryAccessStep emptyStep;

  /// The banner over a library with songs (WI-052), or none.
  final LibraryNotice? notice;

  /// Around the heading (`padding: 4px 8px 4px 20px`).
  static const EdgeInsets headingPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s4,
    OffbeatSpacing.s8,
    OffbeatSpacing.s4,
  );

  static const LibraryLook look = LibraryLook(
    density: OffbeatRowDensity.studio,
    pinnedTop: 14,
    listGap: 12,
    songLengths: true,
  );

  /// The heading's tool icons (`is: 20`, `text-2`).
  static const double toolIconSize = 20;

  /// Space between the end of the content and the bottom of the screen
  /// (the artboard's 172 px of bottom padding, 22 of it the dock's margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ColoredBox(
      color: c.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            sliver: SliverList.list(
              children: [
                LibraryHeading(
                  style: OffbeatType.displayM,
                  padding: headingPadding,
                  tools: [
                    OffbeatIconButton(
                      icon: OffbeatIcons.arrowUpDown,
                      semanticLabel: l10n.librarySort,
                      iconSize: toolIconSize,
                      color: c.text2,
                      onPressed: actions.onSort,
                    ),
                    OffbeatIconButton(
                      icon: OffbeatIcons.layoutGrid,
                      semanticLabel: l10n.libraryShowAsGrid,
                      iconSize: toolIconSize,
                      color: c.text2,
                      selected: layout == LibraryLayout.grid,
                      selectedColor: c.text1,
                      onPressed: actions.onToggleLayout,
                    ),
                    if (list == LibraryList.songs)
                      if (actions.onSelectSongs case final select?)
                        OffbeatIconButton(
                          icon: OffbeatIcons.listChecks,
                          semanticLabel: l10n.selectButton,
                          iconSize: toolIconSize,
                          color: c.text2,
                          onPressed: () => select(null),
                        ),
                    if (list == LibraryList.playlists)
                      if (actions.onNewSmartPlaylist case final smart?)
                        OffbeatIconButton(
                          icon: OffbeatIcons.slidersVertical,
                          semanticLabel: l10n.libraryNewSmartPlaylist,
                          iconSize: toolIconSize,
                          color: c.text2,
                          isLink: true,
                          onPressed: smart,
                        ),
                    OffbeatIconButton(
                      icon: OffbeatIcons.plus,
                      semanticLabel: l10n.libraryNewPlaylist,
                      color: c.text1,
                      isLink: true,
                      onPressed: actions.onNewPlaylist,
                    ),
                  ],
                ),
                LibraryChips(
                  chips: LibraryChip.inMode(AppMode.studio),
                  list: list,
                  actions: actions,
                ),
              ],
            ),
          ),
          ...libraryBodySlivers(
            context,
            content: content,
            failed: failed,
            look: look,
            artworkOf: artworkOf,
            actions: actions,
            currentTrackId: currentTrackId,
            playing: playing,
            emptyStep: emptyStep,
            notice: notice,
          ),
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
