import 'package:flutter/material.dart';

import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/controls/segmented.dart';
import '../../../../design/components/controls/slider.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/motion.dart';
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
    this.mono,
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

  /// The phone's Mono audio (WI-058, ADR-011); null when the phone does
  /// not tell.
  final bool? mono;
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
    this.onMono,
  });

  final VoidCallback onBack;

  /// A new crossfade length in seconds; 0 turns crossfade off.
  final ValueChanged<int> onCrossfade;
  final ValueChanged<bool> onGapless;
  final ValueChanged<bool> onNormaliseVolume;
  final ValueChanged<double> onSpeed;
  final ValueChanged<bool> onResumeAfterCall;
  final ValueChanged<bool> onPauseOnHeadphonesDisconnect;

  /// Opens the phone's Accessibility settings, where Mono audio lives;
  /// null leaves the Mono row out.
  final VoidCallback? onMono;
}

/// Studio's Playback settings (S-51 `B-S51-PlaybackSettings`), WI-042:
/// "Playback" in display-m; Crossfade (WI-043: a slider from Off to 12 s
/// in whole seconds, [OffbeatSliderRow]), Gapless playback, Normalise
/// volume (with its sub-line), Mono audio (WI-058, [PlaybackMonoRow]);
/// Speed: 0.75×, Normal, 1.25×, 1.5× ([steps]); When something interrupts:
/// Resume after a call, Pause when headphones disconnect.
///
/// Left out: the Quality group (ADR-008: nothing to stream or download
/// from local files).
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
                if (actions.onMono case final onMono?)
                  values.mono == null
                      ? OffbeatNavRow(
                          label: l10n.playbackSettingsMono,
                          onTap: onMono,
                        )
                      : PlaybackMonoRow(
                          label: l10n.playbackSettingsMono,
                          hint: l10n.playbackSettingsMonoHint,
                          value: values.mono!,
                          onPressed: onMono,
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

/// "Mono audio" (`B-S51`, WI-058, ADR-011): drawn as the artboard's switch
/// row ([OffbeatSwitchRow]'s look), showing the phone's own Mono audio.
/// Android has no per-app mono, so a tap opens Accessibility settings
/// instead of switching here; screen readers hear the state and [hint].
/// When the phone does not tell its state, the page shows a navigation row
/// instead.
class PlaybackMonoRow extends StatelessWidget {
  const PlaybackMonoRow({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.onPressed,
  });

  final String label;
  final String hint;
  final bool value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return OffbeatPressable(
      toggled: value,
      isLink: true,
      semanticHint: hint,
      onPressed: onPressed,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        offset: OffbeatRowMetrics.focusOffset,
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(
            minHeight: OffbeatRowMetrics.minHeight,
          ),
          padding: OffbeatSwitchRow.padding,
          color: states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : Colors.transparent,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: OffbeatType.bodyL.copyWith(color: colors.tokens.text1),
                ),
              ),
              const SizedBox(width: OffbeatRowMetrics.gap),
              ExcludeSemantics(child: OffbeatSwitchTrack(value: value)),
            ],
          ),
        ),
      ),
    );
  }
}
