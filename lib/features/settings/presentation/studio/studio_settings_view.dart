import 'package:flutter/material.dart';

import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/settings_parts.dart';

/// Studio's Settings (S-60 `B-S60-Settings`), WI-039: grouped rows with
/// icons. The top bar's Mode switch (where Simple has it); "Settings" in
/// display-m; Appearance (the theme), Playback, Equalizer, Sleep timer;
/// Library: Music folders, Storage, Scan for new music; More: Car mode,
/// About Offbeat (the version; the licence page).
///
/// Left out: Account (ADR-008, no accounts in v1); "Downloads and storage"
/// is Storage (ADR-008: the music's size and the caches, Clear cache).
/// Equalizer shows no value until WI-041 decides which output's settings
/// it reads (the artboard's "Warm" is sample data).
class StudioSettingsView extends StatelessWidget {
  const StudioSettingsView({
    super.key,
    required this.values,
    required this.actions,
  });

  final SettingsValues values;
  final SettingsActions actions;

  static const look = SettingsLook(
    headingStyle: OffbeatType.displayM,
    headingBottom: 14,
    dockClearance: 172 - OffbeatDockGeometry.bottomMargin,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsScaffold(
      values: values,
      actions: actions,
      look: look,
      children: [
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              icon: OffbeatIcons.palette,
              label: l10n.settingsAppearance,
              value: settingsThemeText(values.themeMode, l10n),
              onTap: actions.onAppearance,
            ),
            OffbeatNavRow(
              icon: OffbeatIcons.gauge,
              label: l10n.settingsPlaybackRow,
              subtitle: l10n.settingsPlaybackRowBody,
              onTap: actions.onPlayback,
            ),
            OffbeatNavRow(
              icon: OffbeatIcons.slidersVertical,
              label: l10n.settingsEqualizer,
              onTap: actions.onEqualizer,
            ),
            OffbeatNavRow(
              icon: OffbeatIcons.moon,
              label: l10n.settingsSleepTimer,
              value: values.sleepTimer,
              onTap: actions.onSleepTimer,
            ),
          ],
        ),
        SettingsCaption(l10n.settingsLibrary),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              icon: OffbeatIcons.folder,
              label: l10n.settingsMusicFolders,
              value: values.folders,
              onTap: actions.onMusicFolders,
            ),
            OffbeatNavRow(
              icon: OffbeatIcons.smartphone,
              label: l10n.settingsStorage,
              value: values.storage,
              onTap: actions.onStorage,
            ),
            OffbeatNavRow(
              icon: OffbeatIcons.refreshCw,
              label: l10n.settingsScan,
              value: values.scan,
              showChevron: false,
              isLink: false,
              onTap: actions.onScan,
            ),
          ],
        ),
        SettingsCaption(l10n.settingsMore),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              icon: OffbeatIcons.car,
              label: l10n.settingsCarMode,
              onTap: actions.onCarMode,
            ),
            // Account: hidden in v1 (ADR-008).
            OffbeatNavRow(
              icon: OffbeatIcons.info,
              label: l10n.settingsAboutOffbeat,
              value: values.version,
              onTap: actions.onLicences,
            ),
          ],
        ),
      ],
    );
  }
}
