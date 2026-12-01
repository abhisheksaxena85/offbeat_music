import 'package:flutter/material.dart';

import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/browse_tile.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/search_parts.dart';
import '../shared/search_screen_controller.dart';

/// Studio's Search (S-11 `B-S11-Search`), WI-032: the heading in display-m,
/// the field (opens Results; the artboard's voice button is left out,
/// ADR-008), "Recent" and the browse tiles, which open the genre (S-23).
/// Given its content ([SearchPage] feeds it; tests and the comparison
/// screenshots build it with fictional data).
class StudioSearchView extends StatelessWidget {
  const StudioSearchView({
    super.key,
    required this.recent,
    required this.tiles,
    required this.artworkOf,
    required this.onOpenField,
    required this.onOpenRecent,
    required this.onRemoveRecent,
    required this.onClearRecent,
    required this.onOpenTile,
  });

  /// Recent searches, newest first; "Recent" is left out when empty.
  final List<String> recent;

  /// Browse tiles; "Browse" is left out when empty.
  final List<BrowseTile> tiles;
  final SearchArtworkOf artworkOf;

  final VoidCallback onOpenField;
  final ValueChanged<String> onOpenRecent;
  final ValueChanged<String> onRemoveRecent;
  final VoidCallback onClearRecent;
  final ValueChanged<String> onOpenTile;

  /// Around the heading (`padding: 8px 20px 16px`).
  static const EdgeInsets headingPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s8,
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s16,
  );

  /// Space between the end of the content and the bottom of the screen
  /// (the artboards' 172 px of bottom padding, 22 of it the dock's margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// Bottom padding that keeps the last row clear of Studio's dock (S-11,
  /// S-12, S-73).
  static double bottomPaddingOf(BuildContext context) =>
      OffbeatDockGeometry.bottomOf(context) + dockClearance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ColoredBox(
      color: c.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top,
              bottom: bottomPaddingOf(context),
            ),
            sliver: SliverList.list(
              children: [
                Padding(
                  padding: headingPadding,
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.searchTitle,
                      style: OffbeatType.displayM.copyWith(color: c.text1),
                    ),
                  ),
                ),
                SearchFieldButton(onPressed: onOpenField),
                if (recent.isNotEmpty)
                  RecentSearchSection(
                    queries: recent,
                    onOpen: onOpenRecent,
                    onRemove: onRemoveRecent,
                    onClearAll: onClearRecent,
                  ),
                if (tiles.isNotEmpty) ...[
                  OffbeatSectionHeader(title: l10n.searchBrowse, top: 20),
                  OffbeatBrowseTileGrid(
                    tiles: [
                      for (final tile in tiles)
                        OffbeatBrowseTile(
                          label: tile.genre.name,
                          artwork: tile.cover == null
                              ? null
                              : artworkOf(tile.cover!.id),
                          onTap: () => onOpenTile(tile.genre.name),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
