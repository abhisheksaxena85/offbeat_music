import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';

/// One row of the Folders list: a folder or a file.
sealed class FoldersEntry {
  const FoldersEntry({required this.title, this.subtitle, this.onTap});

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
}

/// A folder (or a volume): opens it. Folders left out of the library are
/// listed too, so they can be taken back in.
final class FoldersFolderEntry extends FoldersEntry {
  const FoldersFolderEntry({required super.title, super.subtitle, super.onTap});
}

/// A music file in the folder: plays the folder from it; "more" opens
/// Track options (S-34).
final class FoldersFileEntry extends FoldersEntry {
  const FoldersFileEntry({
    required super.title,
    super.subtitle,
    super.onTap,
    this.onMore,
    this.current = false,
  });

  final VoidCallback? onMore;

  /// The file that is playing (title in the accent, read as "Now playing").
  final bool current;
}

/// What the Folders screen shows at one place in the tree.
final class FoldersViewData {
  const FoldersViewData({
    required this.title,
    this.crumbs = const [],
    this.summary,
    this.entries = const [],
    this.included,
    this.loading = false,
    this.empty = false,
  });

  /// The folder's name (the volume's for its top folder); "Folders" over
  /// the list of volumes.
  final String title;

  /// The path from the volume down to this folder ("Phone", "Music",
  /// "Albums"), the last being this folder; empty over the volumes.
  final List<String> crumbs;

  /// "5 folders, 2 songs", or "Left out of your library".
  final String? summary;
  final List<FoldersEntry> entries;

  /// The "Include in library" switch's value; no switch when null (the
  /// list of volumes).
  final bool? included;

  /// The folder is being read.
  final bool loading;

  /// The library has no folders at all.
  final bool empty;
}

/// What the Folders screen does.
final class FoldersActions {
  const FoldersActions({
    required this.onBack,
    this.onScan,
    this.onPlay,
    this.onInclude,
  });

  /// Back: up one folder, or off the screen at its first level.
  final VoidCallback onBack;

  /// "Scan this folder again"; disabled while null (a scan runs).
  final VoidCallback? onScan;

  /// "Play folder"; no button while null (nothing to play).
  final VoidCallback? onPlay;
  final ValueChanged<bool>? onInclude;
}

/// Studio's Folders (S-24 `B-S24-Folders`), WI-045: top bar with Back and
/// "Scan this folder again"; the crumb trail (label, `text-2`, the current
/// folder `text-1`, chevrons `text-3`); the folder's name in display-m with
/// "5 folders, 2 songs" and the primary "Play folder" pill; then its
/// folders (40 px `surface-1` tile with a folder icon, name, "Artist, 8
/// songs", chevron) and its files (file-music tile, name, "FLAC, 28.4 MB",
/// "more"), 52 px rows.
///
/// Beyond the artboard (it draws no include / exclude control): an
/// "Include in library" switch row under the header (WI-045 decision).
/// The crumbs are not links, as drawn; Back goes up one folder.
class StudioFoldersView extends StatelessWidget {
  const StudioFoldersView({
    super.key,
    required this.data,
    required this.actions,
  });

  final FoldersViewData data;
  final FoldersActions actions;

  /// The artboard's bottom padding less the dock's margin.
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// Lead tile edge (`40px`, radius 6).
  static const double leadSize = 40;

  /// Crumb chevron (`s: 14`) and its gap (`gap: 6px`).
  static const double crumbIcon = 14;
  static const double crumbGap = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    // The artboard has no glow: the plain background.
    return ColoredBox(
      color: t.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            sliver: SliverToBoxAdapter(
              child: OffbeatTopBar(
                onBack: actions.onBack,
                trailing: OffbeatIconButton(
                  icon: OffbeatIcons.refreshCw,
                  iconSize: 20,
                  semanticLabel: l10n.foldersScanAgain,
                  color: t.text2,
                  onPressed: actions.onScan,
                ),
              ),
            ),
          ),
          if (data.crumbs.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                0,
                OffbeatSpacing.screenMargin,
                OffbeatSpacing.s8,
              ),
              sliver: SliverToBoxAdapter(child: _Crumbs(crumbs: data.crumbs)),
            ),
          SliverToBoxAdapter(
            child: _Header(data: data, onPlay: actions.onPlay),
          ),
          if (data.included != null)
            SliverToBoxAdapter(
              child: OffbeatSwitchRow(
                label: l10n.foldersInclude,
                value: data.included!,
                onChanged: actions.onInclude,
              ),
            ),
          if (data.empty)
            SliverToBoxAdapter(
              child: OffbeatEmptyState(
                title: l10n.foldersEmptyTitle,
                body: l10n.foldersEmptyBody,
              ),
            )
          else
            SliverList.builder(
              itemCount: data.entries.length,
              itemBuilder: (context, index) =>
                  _EntryRow(entry: data.entries[index]),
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

class _Crumbs extends StatelessWidget {
  const _Crumbs({required this.crumbs});

  final List<String> crumbs;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    final children = <Widget>[];
    for (var i = 0; i < crumbs.length; i++) {
      final last = i == crumbs.length - 1;
      children.add(
        Text(
          crumbs[i],
          style: OffbeatType.label.copyWith(color: last ? t.text1 : t.text2),
        ),
      );
      if (!last) {
        children.add(
          OffbeatIcon(
            OffbeatIcons.chevronRight,
            size: StudioFoldersView.crumbIcon,
            color: t.text3,
          ),
        );
      }
    }
    // Read as one line: "Phone, Music, Albums".
    return MergeSemantics(
      child: Wrap(
        spacing: StudioFoldersView.crumbGap,
        runSpacing: OffbeatSpacing.s4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.data, required this.onPlay});

  final FoldersViewData data;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final summary = data.summary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        0,
        OffbeatSpacing.screenMargin,
        10,
      ),
      // Name and count on the left, the button at the right; the button
      // goes under them when they need the width (large text).
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: OffbeatSpacing.s12,
        runSpacing: OffbeatSpacing.s12,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  data.title,
                  style: OffbeatType.displayM.copyWith(color: t.text1),
                ),
              ),
              if (summary != null) ...[
                const SizedBox(height: 2),
                Text(
                  summary,
                  style: OffbeatType.label
                      .copyWith(fontWeight: FontWeight.w400, color: t.text2)
                      .withTabularFigures(),
                ),
              ],
            ],
          ),
          if (onPlay != null)
            OffbeatPillButton(
              label: l10n.foldersPlay,
              icon: OffbeatIcons.play,
              iconFilled: true,
              variant: OffbeatPillVariant.primary,
              size: OffbeatPillSize.medium,
              onPressed: onPlay,
            ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final FoldersEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final entry = this.entry;
    Widget lead(IconData icon) => Container(
      width: StudioFoldersView.leadSize,
      height: StudioFoldersView.leadSize,
      decoration: BoxDecoration(
        color: t.surface1,
        borderRadius: BorderRadius.circular(OffbeatRadii.sleeveSmall),
      ),
      alignment: Alignment.center,
      child: OffbeatIcon(icon, size: 20, color: t.text2),
    );
    return switch (entry) {
      FoldersFolderEntry() => OffbeatListRow(
        title: entry.title,
        subtitle: entry.subtitle,
        density: OffbeatRowDensity.studio,
        lead: lead(OffbeatIcons.folder),
        // Not a button: the whole row opens the folder.
        trailing: SizedBox.square(
          dimension: OffbeatSpacing.minTouchTarget,
          child: Center(
            child: OffbeatIcon(
              OffbeatIcons.chevronRight,
              size: 20,
              color: t.text3,
            ),
          ),
        ),
        onTap: entry.onTap,
      ),
      FoldersFileEntry() => OffbeatListRow(
        title: entry.title,
        subtitle: entry.subtitle,
        density: OffbeatRowDensity.studio,
        current: entry.current,
        lead: lead(OffbeatIcons.fileMusic),
        trailing: OffbeatIconButton(
          icon: OffbeatIcons.ellipsis,
          iconSize: 20,
          semanticLabel: l10n.foldersFileOptions(entry.title),
          color: t.text2,
          onPressed: entry.onMore,
        ),
        onTap: entry.onTap,
      ),
    };
  }
}
