import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/mode_switch.dart';
import '../../../../app/routes/route_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/settings_providers.dart';
import '../../domain/settings_repository.dart';
import '../../domain/settings_values.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/presentation/shared/library_parts.dart';
import '../../../player/data/equalizer_providers.dart';
import '../../../player/data/sleep_timer_providers.dart';
import '../simple/simple_settings_view.dart';
import '../studio/studio_settings_view.dart';
import 'settings_controller.dart';
import 'music_folders_sheet.dart';
import 'settings_parts.dart';
import 'storage_sheet.dart';

// Settings' wiring, once for both modes (ADR-001; WI-039): what it reads,
// where taps go. Each mode's layout draws it: `simple/` and `studio/`.

/// Settings (S-60), opened below the tab at [base] (`/s/home`), where the
/// screens it opens go too. Every control writes the settings store at
/// once; the app follows live (the theme is `OffbeatApp`'s).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, required this.mode, required this.base});

  final AppMode mode;
  final String base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final step = ref.watch(settingsScanProvider);
    final now = ref.watch(settingsNowProvider)();
    final studio = mode == AppMode.studio;
    void push(ShellScreen screen) =>
        unawaited(context.push(screen.locationUnder(base)));

    final values = SettingsValues(
      mode: mode,
      themeMode: ref.watch(themeModeSettingProvider),
      crossfade: ref.watch(crossfadeEnabledSettingProvider),
      gapless: ref.watch(gaplessSettingProvider),
      normaliseVolume: ref.watch(normaliseVolumeSettingProvider),
      folders: settingsFoldersText(
        ref.watch(includedFoldersSettingProvider),
        l10n,
        excluded: ref.watch(excludedFoldersSettingProvider),
      ),
      scan: settingsScanText(
        step,
        ref.watch(lastScanAtSettingProvider),
        now,
        l10n,
      ),
      scanning: step == SettingsScanStep.scanning,
      sleepTimer: studio
          ? settingsSleepTimerText(
              ref.watch(sleepTimerStateProvider).value ??
                  ref.watch(sleepTimerProvider).state,
              ref.watch(sleepTimerRemainingProvider).value,
              l10n,
            )
          : '',
      equalizer: studio
          ? settingsEqualizerText(ref.watch(currentEqProvider), l10n)
          : '',
      storage: studio
          ? settingsSizeText(
              ref.watch(librarySizeBytesProvider).value ?? 0,
              l10n,
            )
          : '',
    );

    final actions = SettingsActions(
      onBack: () => context.pop(),
      onSwitchMode: (to) =>
          unawaited(ref.read(modeSwitchProvider).switchTo(to)),
      onTheme: (theme) => storeSetting(
        () => ref.read(themeModeSettingProvider.notifier).set(theme),
      ),
      onCrossfade: (on) => storeSetting(
        () => ref.read(crossfadeEnabledSettingProvider.notifier).set(on),
      ),
      onGapless: (on) =>
          storeSetting(() => ref.read(gaplessSettingProvider.notifier).set(on)),
      onNormaliseVolume: (on) => storeSetting(
        () => ref.read(normaliseVolumeSettingProvider.notifier).set(on),
      ),
      // Studio: S-24 Folders; Simple: a sheet of folder switches (WI-045).
      onMusicFolders: ShellScreens.folders.isIn(mode)
          ? () => push(ShellScreens.folders)
          : () => unawaited(
              showLibrarySheet(context, (_) => const MusicFoldersSheet()),
            ),
      onScan: () => unawaited(ref.read(settingsScanProvider.notifier).scan()),
      onLicences: () => unawaited(showOffbeatLicences(context)),
      onAppearance: studio ? () => push(ShellScreens.appearance) : null,
      onPlayback: studio ? () => push(ShellScreens.playbackSettings) : null,
      onEqualizer: studio ? () => push(ShellScreens.equalizer) : null,
      onSleepTimer: studio ? () => push(ShellScreens.sleepTimer) : null,
      onStorage: studio
          ? () => unawaited(
              showLibrarySheet(context, (_) => const StorageSheet()),
            )
          : null,
      onCarMode: studio ? () => push(ShellScreens.carMode) : null,
    );

    return switch (mode) {
      AppMode.simple => SimpleSettingsView(values: values, actions: actions),
      AppMode.studio => StudioSettingsView(values: values, actions: actions),
    };
  }
}

/// Stores a setting; a write the phone refuses leaves the control as it
/// was (the provider keeps the stored value) instead of failing the app.
void storeSetting(Future<void> Function() write) {
  unawaited(
    Future<void>.sync(write).catchError((Object error) {
      debugPrint('Setting not stored: $error');
    }, test: (error) => error is SettingsWriteException),
  );
}
