import 'package:flutter/material.dart';

import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/controls/segmented.dart';
import '../../../../design/components/controls/slider.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../player/presentation/shared/studio_hub_page.dart'
    show studioHubCrossfadeText, studioHubSpeedText;
import '../../domain/settings_repository.dart' show SettingsLimits;
import '../shared/settings_parts.dart';

/// What Playback settings shows ([PlaybackSettingsPage] reads it from the
/// settings).
final class PlaybackSettingsValues {
  const PlaybackSettingsValues({
    required this.crossfadeSeconds,
    required this.gapless,
    required this.normaliseVolume,
    required this.speed,
    required this.resumeAfterCall,
    required this.pauseOnHeadphonesDisconnect,
  });

  /// The crossfade length in seconds, 0 while crossfade is off (the
  /// slider's left end).
  final int crossfadeSeconds;
  final bool gapless;
  final bool normaliseVolume;

  /// The stored speed (1.0 = Normal).
  final double speed;
  final bool resumeAfterCall;
  final bool pauseOnHeadphonesDisconnect;
}

/// What its controls do; each stores its setting at once and playback
/// follows (`playbackSettingsSyncProvider`, the handler's interruption
/// preferences).
final class PlaybackSettingsActions {
  const PlaybackSettingsActions({
    required this.onBack,
    required this.onCrossfade,
    required this.onGapless,
    required this.onNormaliseVolume,
    required this.onSpeed,
    required this.onResumeAfterCall,
    required this.onPauseOnHeadphonesDisconnect,
  });

  final VoidCallback onBack;

  /// A new crossfade length in seconds; 0 turns crossfade off.
  final ValueChanged<int> onCrossfade;
  final ValueChanged<bool> onGapless;
  final ValueChanged<bool> onNormaliseVolume;
  final ValueChanged<double> onSpeed;
  final ValueChanged<bool> onResumeAfterCall;
  final ValueChanged<bool> onPauseOnHeadphonesDisconnect;
}

/// Studio's Playback settings (S-51 `B-S51-PlaybackSettings`), WI-042:
/// "Playback" in display-m; Crossfade (WI-043: a slider from Off to 12 s
/// in whole seconds, [OffbeatSliderRow]), Gapless playback, Normalise
/// volume (with its sub-line); Speed: 0.75×, Normal, 1.25×, 1.5× ([steps]);
/// When something interrupts: Resume after a call, Pause when headphones
/// disconnect.
///
/// Left out: Mono audio and the Quality group (ADR-008: no mono in the
/// engine, nothing to stream or download from local files).
class StudioPlaybackSettingsView extends StatelessWidget {
  const StudioPlaybackSettingsView({
    super.key,
    required this.values,
    required this.actions,
  });

  final PlaybackSettingsValues values;
  final PlaybackSettingsActions actions;

  /// The speeds the artboard draws.
  static const steps = [0.75, 1.0, 1.25, 1.5];

  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    // A speed stored some other way (0.5–2.0) selects no step.
    final step = steps.contains(values.speed) ? values.speed : null;
    return ColoredBox(
      color: t.bg,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top,
          bottom: OffbeatDockGeometry.bottomOf(context) + dockClearance,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OffbeatTopBar(onBack: actions.onBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                0,
                OffbeatSpacing.screenMargin,
                14,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.playbackSettingsTitle,
                  style: OffbeatType.displayM.copyWith(color: t.text1),
                ),
              ),
            ),
            OffbeatGroup(
              children: [
                OffbeatSliderRow(
                  label: l10n.playbackSettingsCrossfade,
                  value: values.crossfadeSeconds,
                  min: 0,
                  max: SettingsLimits.crossfadeMaxSeconds,
                  valueText: (s) => s == 0
                      ? l10n.playbackSettingsCrossfadeOff
                      : l10n.playbackSettingsCrossfadeSeconds(s),
                  semanticValueText: (s) => studioHubCrossfadeText(
                    enabled: s > 0,
                    seconds: s,
                    l10n: l10n,
                  ),
                  minLabel: l10n.playbackSettingsCrossfadeOff,
                  maxLabel: l10n.playbackSettingsCrossfadeSeconds(
                    SettingsLimits.crossfadeMaxSeconds,
                  ),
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
            SettingsCaption(l10n.playbackSettingsSpeed),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OffbeatSpacing.screenMargin,
              ),
              child: OffbeatSegmentedControl<double?>(
                semanticLabel: l10n.playbackSettingsSpeed,
                selected: step,
                onChanged: (speed) {
                  if (speed != null) actions.onSpeed(speed);
                },
                segments: [
                  for (final speed in steps)
                    OffbeatSegment(speed, studioHubSpeedText(speed, l10n)),
                ],
              ),
            ),
            SettingsCaption(l10n.playbackSettingsInterruptions),
            OffbeatGroup(
              children: [
                OffbeatSwitchRow(
                  label: l10n.playbackSettingsResumeAfterCall,
                  value: values.resumeAfterCall,
                  onChanged: actions.onResumeAfterCall,
                ),
                OffbeatSwitchRow(
                  label: l10n.playbackSettingsPauseOnDisconnect,
                  value: values.pauseOnHeadphonesDisconnect,
                  onChanged: actions.onPauseOnHeadphonesDisconnect,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
