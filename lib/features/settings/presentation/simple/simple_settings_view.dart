import 'package:flutter/material.dart';

import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/settings_parts.dart';

/// Simple's Settings (S-60 `A-S60-Settings`), WI-039: one short page. The
/// top bar's Mode switch; "Settings" in display-l; Theme (System, Dark,
/// Light); Playback: Crossfade between songs, Gapless playback, Normalise
/// volume; Library: Music folders, Scan for new music (when the library
/// was last scanned); About: Version, Open-source licences.
///
/// Music folders has no chevron in Simple until WI-045 builds choosing
/// folders (S-24 Folders is a Studio screen); it shows the folders the
/// library reads.
class SimpleSettingsView extends StatelessWidget {
  const SimpleSettingsView({
    super.key,
    required this.values,
    required this.actions,
  });

  final SettingsValues values;
  final SettingsActions actions;

  static const look = SettingsLook(
    headingStyle: OffbeatType.displayL,
    headingBottom: 18,
    dockClearance: 120 - OffbeatDockGeometry.bottomMargin,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsScaffold(
      values: values,
      actions: actions,
      look: look,
      children: [
        SettingsCaption(l10n.settingsTheme, first: true),
        SettingsThemeControl(
          themeMode: values.themeMode,
          onChanged: actions.onTheme,
        ),
        SettingsCaption(l10n.settingsPlayback),
        OffbeatGroup(
          children: [
            OffbeatSwitchRow(
              label: l10n.settingsCrossfade,
              value: values.crossfade,
              onChanged: actions.onCrossfade,
            ),
            OffbeatSwitchRow(
              label: l10n.settingsGapless,
              value: values.gapless,
              onChanged: actions.onGapless,
            ),
            OffbeatSwitchRow(
              label: l10n.settingsNormaliseVolume,
              subtitle: l10n.settingsNormaliseVolumeBody,
              value: values.normaliseVolume,
              onChanged: actions.onNormaliseVolume,
            ),
          ],
        ),
        SettingsCaption(l10n.settingsLibrary),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              label: l10n.settingsMusicFolders,
              value: values.folders,
              onTap: actions.onMusicFolders,
            ),
            OffbeatNavRow(
              label: l10n.settingsScan,
              value: values.scan,
              showChevron: false,
              isLink: false,
              onTap: actions.onScan,
            ),
          ],
        ),
        SettingsCaption(l10n.settingsAbout),
        OffbeatGroup(
          children: [
            OffbeatNavRow(
              label: l10n.settingsVersion,
              value: values.version,
              onTap: null,
            ),
            OffbeatNavRow(
              label: l10n.settingsLicences,
              onTap: actions.onLicences,
            ),
          ],
        ),
      ],
    );
  }
}
