import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/data/source/folder_choices.dart';
import '../../../library/domain/folder_tree.dart';
import '../../../library/presentation/shared/folders_parts.dart';

/// Simple's "Music folders" (S-60 `A-S60-Settings`; owner decision
/// 2026-12-02, option A; WI-045): a small sheet listing the music folders,
/// the folders at the top of each storage ("Music", "Download") and any
/// folder left out, each with a switch. Off leaves the folder's music out
/// of the library, on takes it back; either updates the library (a scan),
/// with the same rules as Studio's Folders (S-24). No crumbs or file lists:
/// those are Studio's. Built like Storage: the sort sheet's title, a line
/// of help, a group of switch rows.
class MusicFoldersSheet extends ConsumerWidget {
  const MusicFoldersSheet({super.key});

  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s4,
    OffbeatSpacing.screenMargin,
    14,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final rules = ref.watch(folderChoicesProvider);
    final roots = ref.watch(folderRootsProvider).value ?? const <FolderRoot>[];
    final choices = musicFolderChoices(
      roots: roots,
      topFolders: {
        for (final root in roots)
          root.folder.path: ref
              .watch(folderContentsProvider(root.folder.path))
              .value,
      },
      rules: rules,
    );

    Future<void> change(MusicFolderChoice choice, bool include) async {
      final name = folderDisplayName(choice.path, choice.volume, l10n);
      final view = View.of(context);
      final direction = Directionality.of(context);
      try {
        await ref
            .read(folderChoicesProvider.notifier)
            .setIncluded(choice.path, include: include);
      } catch (error) {
        // A store that refuses the rules: the switch stays as it was.
        debugPrint('Folder rule not stored: $error');
        return;
      }
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          include
              ? l10n.foldersIncludedAnnouncement(name)
              : l10n.foldersLeftOutAnnouncement(name),
          direction,
        ),
      );
    }

    return OffbeatSheet(
      semanticLabel: l10n.settingsMusicFolders,
      bottomPadding: math.max(30, MediaQuery.viewPaddingOf(context).bottom),
      header: Padding(
        padding: headerPadding,
        child: Semantics(
          header: true,
          child: Text(
            l10n.settingsMusicFolders,
            style: OffbeatType.title.copyWith(color: c.text1),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              0,
              OffbeatSpacing.screenMargin,
              OffbeatSpacing.s12,
            ),
            child: Text(
              l10n.settingsMusicFoldersBody,
              style: OffbeatType.label.copyWith(
                fontWeight: FontWeight.w400,
                color: c.text2,
              ),
            ),
          ),
          if (choices.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OffbeatSpacing.screenMargin,
              ),
              child: Text(
                l10n.foldersEmptyTitle,
                style: OffbeatType.body.copyWith(color: c.text2),
              ),
            )
          else
            OffbeatGroup(
              children: [
                for (final choice in choices)
                  OffbeatSwitchRow(
                    label: folderDisplayName(choice.path, choice.volume, l10n),
                    subtitle: choice.songs == null || !choice.included
                        ? l10n.foldersVolumeLeftOut(
                            storageVolumeName(choice.volume, l10n),
                          )
                        : l10n.foldersVolumeDetails(
                            storageVolumeName(choice.volume, l10n),
                            l10n.foldersSongCount(choice.songs!),
                          ),
                    value: choice.included,
                    onChanged: (include) => unawaited(change(choice, include)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
