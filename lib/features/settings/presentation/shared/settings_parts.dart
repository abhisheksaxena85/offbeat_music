import 'package:flutter/material.dart';

import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/segmented.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/app_version.dart';
import '../../domain/settings_values.dart';

// Settings' parts (S-60; WI-039), shared by Simple's and Studio's layouts
// (`simple/simple_settings_view.dart`, `studio/`): what the screen shows,
// what its rows do, its frame and the pieces both draw.

/// What Settings shows ([SettingsPage] reads it from the providers; tests
/// and the comparison screenshots build it with fictional values).
final class SettingsValues {
  const SettingsValues({
    required this.mode,
    required this.themeMode,
    required this.crossfade,
    required this.gapless,
    required this.normaliseVolume,
    required this.folders,
    required this.scan,
    this.scanning = false,
    this.version = offbeatVersion,
    this.sleepTimer = '',
    this.equalizer = '',
    this.storage = '',
  });

  final AppMode mode;
  final ThemeMode themeMode;

  /// Simple's three playback switches.
  final bool crossfade;
  final bool gapless;
  final bool normaliseVolume;

  /// "Music folders"' value ("All folders", "2 folders").
  final String folders;

  /// "Scan for new music"' value ("Today, 6:40 pm", "Scanning…").
  final String scan;

  /// A scan started from here runs (the row does nothing meanwhile).
  final bool scanning;
  final String version;

  /// Studio's "Sleep timer" value ("Off", "24 min", "Track end").
  final String sleepTimer;

  /// Studio's "Equalizer" value (WI-041): the current output's preset
  /// ("Warm", "Custom"), or "Off".
  final String equalizer;

  /// Studio's "Storage" value: what the music takes ("4.2 GB").
  final String storage;
}

/// What Settings' controls do ([SettingsPage] wires them).
final class SettingsActions {
  const SettingsActions({
    required this.onBack,
    required this.onSwitchMode,
    required this.onTheme,
    required this.onCrossfade,
    required this.onGapless,
    required this.onNormaliseVolume,
    required this.onScan,
    required this.onLicences,
    this.onMusicFolders,
    this.onAppearance,
    this.onPlayback,
    this.onEqualizer,
    this.onSleepTimer,
    this.onStorage,
    this.onCarMode,
  });

  final VoidCallback onBack;

  /// The Mode switch: the other mode, through WI-027's `ModeSwitch` (the
  /// person stays on Settings, playback goes on).
  final ValueChanged<AppMode> onSwitchMode;
  final ValueChanged<ThemeMode> onTheme;
  final ValueChanged<bool> onCrossfade;
  final ValueChanged<bool> onGapless;
  final ValueChanged<bool> onNormaliseVolume;

  /// "Music folders": S-24 Folders in Studio, the Music folders sheet in
  /// Simple (WI-045); null shows the row as information only.
  final VoidCallback? onMusicFolders;

  /// "Scan for new music".
  final VoidCallback onScan;

  /// "Open-source licences" (Studio: "About Offbeat").
  final VoidCallback onLicences;

  /// Studio's rows: S-61 Appearance, S-51 Playback, S-50 Equalizer, S-36
  /// Sleep timer, Storage (ADR-008), S-40 Car mode. Null in Simple.
  final VoidCallback? onAppearance;
  final VoidCallback? onPlayback;
  final VoidCallback? onEqualizer;
  final VoidCallback? onSleepTimer;
  final VoidCallback? onStorage;
  final VoidCallback? onCarMode;
}

/// The theme's name as Studio's Appearance row shows it.
String settingsThemeText(ThemeMode mode, AppLocalizations l10n) =>
    switch (mode) {
      ThemeMode.system => l10n.settingsThemeSystem,
      ThemeMode.dark => l10n.settingsThemeDark,
      ThemeMode.light => l10n.settingsThemeLight,
    };

/// The sizes one mode's Settings uses.
final class SettingsLook {
  const SettingsLook({
    required this.headingStyle,
    required this.headingBottom,
    required this.dockClearance,
  });

  /// "Settings": display-l in Simple, display-m in Studio.
  final TextStyle headingStyle;

  /// Space under the heading (`padding: 0 20px 18px` / `14px`).
  final double headingBottom;

  /// Space between the content's end and the dock's margin (the shell's
  /// dock floats over Settings, which the artboards draw without it).
  final double dockClearance;
}

/// Settings' frame: the top bar (back, the Mode switch at the right, the
/// same place in both modes), the heading, [children], and room for the
/// dock at the end. Scrolls as one column (a short page: every row is
/// built, so a screen reader reaches all of them).
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    super.key,
    required this.values,
    required this.actions,
    required this.look,
    required this.children,
  });

  final SettingsValues values;
  final SettingsActions actions;
  final SettingsLook look;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ColoredBox(
      color: c.bg,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top,
          bottom: OffbeatDockGeometry.bottomOf(context) + look.dockClearance,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OffbeatTopBar(
              onBack: actions.onBack,
              trailing: OffbeatModeSwitch(
                isStudio: values.mode == AppMode.studio,
                onChanged: (studio) => actions.onSwitchMode(
                  studio ? AppMode.studio : AppMode.simple,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                0,
                OffbeatSpacing.screenMargin,
                look.headingBottom,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.settingsTitle,
                  style: look.headingStyle.copyWith(color: c.text1),
                ),
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A caption above a group (`K.caption`: label type in `text-2`, indented
/// 36), as `OffbeatCaption` draws it; [first] drops the 24 px above it, as
/// the artboards do for the first caption under the heading.
class SettingsCaption extends StatelessWidget {
  const SettingsCaption(this.text, {super.key, this.first = false});

  final String text;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(36, first ? 0 : OffbeatSpacing.s24, 36, 8),
      child: Semantics(
        header: true,
        child: Text(text, style: OffbeatType.label.copyWith(color: t.text2)),
      ),
    );
  }
}

/// The theme control (`K.segment`): System, Dark, Light, read out as
/// "Theme". Changes the whole app at once (the stored theme is what
/// `OffbeatApp` shows).
class SettingsThemeControl extends StatelessWidget {
  const SettingsThemeControl({
    super.key,
    required this.themeMode,
    required this.onChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: OffbeatSegmentedControl<ThemeMode>(
        semanticLabel: l10n.settingsTheme,
        selected: themeMode,
        onChanged: onChanged,
        segments: [
          OffbeatSegment(ThemeMode.system, l10n.settingsThemeSystem),
          OffbeatSegment(ThemeMode.dark, l10n.settingsThemeDark),
          OffbeatSegment(ThemeMode.light, l10n.settingsThemeLight),
        ],
      ),
    );
  }
}

/// Opens Flutter's licence page above everything (it covers the dock), in
/// the app's colours: the page and its bar on `bg`, the package list on
/// `surface-1`, titles in the app's type. Lists the bundled font's and
/// icons' licences with the packages' (registered by `OffbeatApp`).
Future<void> showOffbeatLicences(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final c = theme.extension<OffbeatColors>()!;
  final styled = theme.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.text1,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: OffbeatType.title.copyWith(color: c.text1),
    ),
    cardColor: c.surface1,
    cardTheme: CardThemeData(color: c.surface1, elevation: 0),
    listTileTheme: ListTileThemeData(
      textColor: c.text1,
      iconColor: c.text2,
      titleTextStyle: OffbeatType.bodyL.copyWith(color: c.text1),
      subtitleTextStyle: OffbeatType.label.copyWith(
        fontWeight: FontWeight.w400,
        color: c.text2,
      ),
    ),
  );
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (context) => Theme(
        data: styled,
        child: LicensePage(
          applicationName: l10n.appTitle,
          applicationVersion: offbeatVersion,
        ),
      ),
    ),
  );
}
