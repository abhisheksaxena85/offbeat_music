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

/// Simple's Library (S-13 `A-S13-Library`), WI-033: "Library" in
/// display-l with the + button, the type chips (Playlists, Albums, Artists,
/// Songs; the artboard's Downloaded chip is left out, ADR-008), "Pinned"
/// with three tiles a row, then the list in Simple's density (60 px rows,
/// 48 px sleeves). No sort or grid: each list in its default order.
/// Given its content ([LibraryPage] feeds it; tests and the comparison
/// screenshots build it with fictional data).
class SimpleLibraryView extends StatelessWidget {
  const SimpleLibraryView({
    super.key,
    required this.list,
    required this.content,
    required this.failed,
    required this.artworkOf,
    required this.actions,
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
  final MediaId? currentTrackId;
  final bool playing;

  /// Access to the phone's music, for the empty Library (S-72).
  final LibraryAccessStep emptyStep;

  /// The banner over a library with songs (WI-052), or none.
  final LibraryNotice? notice;

  /// Around the heading (`padding: 8px 8px 12px 20px`).
  static const EdgeInsets headingPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s8,
    OffbeatSpacing.s8,
    OffbeatSpacing.s12,
  );

  static const LibraryLook look = LibraryLook(
    density: OffbeatRowDensity.simple,
    pinnedTop: 22,
    listGap: 18,
    songLengths: false,
  );

  /// Space between the end of the content and the bottom of the screen
  /// (the artboard's 120 px of bottom padding, 22 of it the dock's margin).
  static const double dockClearance = 120 - OffbeatDockGeometry.bottomMargin;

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
                  style: OffbeatType.displayL,
                  padding: headingPadding,
                  tools: [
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
                  chips: LibraryChip.inMode(AppMode.simple),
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
