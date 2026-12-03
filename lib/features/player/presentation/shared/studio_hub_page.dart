import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/routes/route_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/data/settings_providers.dart';
import '../../../settings/domain/eq_settings.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/audio_output_providers.dart';
import '../../data/equalizer_providers.dart';
import '../../data/sleep_timer_providers.dart';
import '../../domain/sleep_timer_state.dart';
import '../studio/studio_hub_view.dart';
import '../studio/studio_now_playing_view.dart';
import 'equalizer_controller.dart';
import 'now_playing_controller.dart';
import 'sleep_timer_controller.dart';

// The Studio tab's wiring (S-14, Studio only; WI-040): each tool's live
// value from its setting or the running timer, and where each card goes.
// The screens it opens are registered below the tab (`/x/studio/…`).

/// The Studio tab (S-14): [StudioHubView] with the live values.
///
/// - Equalizer → S-50; Crossfade and Speed → Playback settings (S-51);
///   Sleep timer → its sheet (S-36); Output → Output device (S-37); Car
///   mode → S-40; Visualizer → S-39 (WI-060).
/// - The equalizer card shows the settings of the output music plays to
///   now (kept per output, WI-021; WI-041): their curve, and "Warm, for
///   Studio Buds" or "Off".
/// - Output names the output music goes to as Now Playing's output chip
///   does ([StudioNowPlayingChips.outputLabel]), the Cast device while
///   casting (WI-063); no line until it is known.
class StudioHubPage extends ConsumerWidget {
  const StudioHubPage({super.key});

  /// Where the tab is; the screens it opens go below it.
  static final String location = AppRoutes.tab(AppMode.studio, ShellTab.studio);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final eq = ref.watch(currentEqProvider);
    final output = ref.watch(currentAudioOutputProvider).value;
    final castTarget = ref.watch(nowPlayingCastTargetProvider);
    void push(ShellScreen screen) =>
        unawaited(context.push(screen.locationUnder(location)));

    return StudioHubView(
      values: StudioHubValues(
        eqGainsDb: eq.gainsDb,
        equalizer: studioHubEqualizerText(
          eq,
          StudioNowPlayingChips.outputLabel(
            l10n,
            ref.watch(equalizerOutputProvider),
          ),
          l10n,
        ),
        crossfade: studioHubCrossfadeText(
          enabled: ref.watch(crossfadeEnabledSettingProvider),
          seconds: ref.watch(crossfadeSecondsSettingProvider),
          l10n: l10n,
        ),
        sleepTimer: studioHubSleepTimerText(
          ref.watch(sleepTimerStateProvider).value ??
              ref.watch(sleepTimerProvider).state,
          ref.watch(sleepTimerRemainingProvider).value,
          l10n,
        ),
        speed: studioHubSpeedText(
          ref.watch(playbackSpeedSettingProvider),
          l10n,
        ),
        output: castTarget != null
            ? l10n.nowPlayingOutputCast(castTarget.name)
            : output == null
            ? null
            : StudioNowPlayingChips.outputLabel(l10n, output),
      ),
      actions: StudioHubActions(
        onEqualizer: () => push(ShellScreens.equalizer),
        onCrossfade: () => push(ShellScreens.playbackSettings),
        onSleepTimer: () => push(ShellScreens.sleepTimer),
        onOutput: () => push(ShellScreens.outputDevice),
        onSpeed: () => push(ShellScreens.playbackSettings),
        onCarMode: () => push(ShellScreens.carMode),
        onVisualizer: () => push(ShellScreens.visualizer),
      ),
    );
  }
}

/// The Equalizer card's line (`B-S14-Studio`): "Warm, for Studio Buds"
/// (the curve's name and the [output] it is kept for) while it is on,
/// else "Off".
String studioHubEqualizerText(
  EqSettings eq,
  String output,
  AppLocalizations l10n,
) => eq.enabled
    ? l10n.studioHubEqualizerFor(eqName(eq, l10n), output)
    : l10n.studioHubOff;

/// The Crossfade tile's line: "6 seconds", or "Off".
String studioHubCrossfadeText({
  required bool enabled,
  required int seconds,
  required AppLocalizations l10n,
}) => enabled ? l10n.studioHubCrossfadeSeconds(seconds) : l10n.studioHubOff;

/// The Sleep timer tile's line: "Off", the time left ("24 min") or "Track
/// end".
String studioHubSleepTimerText(
  SleepTimerState state,
  Duration? left,
  AppLocalizations l10n,
) => state is SleepTimerOff
    ? l10n.studioHubOff
    : sleepTimerToolLabel(state, left, l10n);

/// The Speed tile's line: "Normal" at 1×, else the speed with no trailing
/// zeros ("0.75×", "1.5×", "2×").
String studioHubSpeedText(double speed, AppLocalizations l10n) {
  if (speed == 1) return l10n.studioHubSpeedNormal;
  final digits = speed
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return l10n.studioHubSpeedTimes(digits);
}
