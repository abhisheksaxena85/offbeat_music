import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/data/library_providers.dart';
import 'settings_controller.dart';

/// Studio's Storage (WI-039; ADR-008: it replaces "Downloads and storage",
/// which has no artboard of its own): a sheet with what the music takes
/// on the phone, what Offbeat's caches take (album artwork thumbnails and
/// waveforms), and "Clear cache". Built from the kit's parts: the sort
/// sheet's title, a group of information rows, a secondary pill.
class StorageSheet extends ConsumerWidget {
  const StorageSheet({super.key});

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
    final music = ref.watch(librarySizeBytesProvider).value;
    final cache = ref.watch(settingsCacheBytesProvider);
    final scanning =
        ref.watch(settingsScanProvider) == SettingsScanStep.scanning;

    Future<void> clear() async {
      await ref.read(settingsClearCacheProvider)();
      // Pictures already decoded would still show the removed files.
      PaintingBinding.instance.imageCache.clear();
      if (!context.mounted) return;
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          l10n.settingsStorageCleared,
          Directionality.of(context),
        ),
      );
    }

    return OffbeatSheet(
      semanticLabel: l10n.settingsStorage,
      bottomPadding: math.max(30, MediaQuery.viewPaddingOf(context).bottom),
      header: Padding(
        padding: headerPadding,
        child: Semantics(
          header: true,
          child: Text(
            l10n.settingsStorage,
            style: OffbeatType.title.copyWith(color: c.text1),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OffbeatGroup(
            children: [
              OffbeatNavRow(
                label: l10n.settingsStorageMusic,
                value: music == null ? '' : settingsSizeText(music, l10n),
                onTap: null,
              ),
              OffbeatNavRow(
                label: l10n.settingsStorageCache,
                value: cache.value == null
                    ? ''
                    : settingsSizeText(cache.value!, l10n),
                onTap: null,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              36,
              OffbeatSpacing.s12,
              36,
              OffbeatSpacing.s16,
            ),
            child: Text(
              l10n.settingsStorageClearBody,
              style: OffbeatType.label.copyWith(
                fontWeight: FontWeight.w400,
                color: c.text2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OffbeatSpacing.screenMargin,
            ),
            child: OffbeatPillButton(
              label: l10n.settingsStorageClear,
              variant: OffbeatPillVariant.secondaryOnSheet,
              size: OffbeatPillSize.medium,
              onPressed: scanning || cache.value == 0
                  ? null
                  : () => unawaited(clear()),
            ),
          ),
        ],
      ),
    );
  }
}
