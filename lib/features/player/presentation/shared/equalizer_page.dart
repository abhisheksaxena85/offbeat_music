import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/data/settings_providers.dart';
import '../../../settings/domain/eq_settings.dart';
import '../../../settings/presentation/shared/settings_page.dart'
    show storeSetting;
import '../../data/effects_providers.dart';
import '../../data/equalizer_providers.dart';
import '../../domain/audio_output.dart';
import '../../domain/eq_band_mapping.dart';
import '../../domain/sound_effects.dart';
import '../studio/studio_equalizer_view.dart';
import '../studio/studio_now_playing_view.dart';
import 'equalizer_controller.dart';

/// The Equalizer (S-50, Studio only; WI-041): the settings of the output
/// music plays to now ("Saved for …", kept per output, WI-021), on the
/// device's bands ([equalizerMappingProvider]; the designed seven until
/// the player has loaded audio once). Every change is stored at once;
/// [equalizerSyncProvider] plays it. Bass boost and Wider stereo (WI-058)
/// show for the effects the phone has ([availableEffectsProvider]; none
/// until it answers) and are kept per output too
/// (`effectsSyncProvider` plays them).
///
/// [base] is where the screen was opened; Output (S-37) opens below it.
class EqualizerPage extends ConsumerWidget {
  const EqualizerPage({super.key, required this.base});

  final String base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final output = ref.watch(equalizerOutputProvider);
    final eq = ref.watch(currentEqProvider);
    final mapping =
        ref.watch(equalizerMappingProvider).value ?? EqBandMapping.design;
    final slots = equalizerSlots(eq, mapping);
    final effects = ref.watch(currentEffectsProvider);
    final available = ref.watch(availableEffectsProvider).value ?? const {};

    void store(EqSettings next) => storeSetting(
      () => ref.read(eqSettingProvider(output.routeId).notifier).set(next),
    );

    return StudioEqualizerView(
      values: EqualizerValues(
        enabled: eq.enabled,
        presetId: eq.presetId,
        slots: slots,
        output: StudioNowPlayingChips.outputLabel(l10n, output),
        outputIsSpeaker: output.kind == AudioOutputKind.speaker,
        summary: equalizerSummary(eq, slots, l10n),
        effects: {
          for (final effect in SoundEffect.values)
            if (available.contains(effect)) effect: effects.isOn(effect),
        },
      ),
      actions: EqualizerActions(
        onBack: () => context.pop(),
        onEnabled: (on) => store(eqWithEnabled(eq, on)),
        onPreset: (preset) => store(eqWithPreset(preset)),
        onSlot: (slot, gain) => store(eqWithSlot(eq, mapping, slot, gain)),
        onReset: () => store(eqReset(eq)),
        onEffect: (effect, on) => storeSetting(() {
          final next = ref.read(currentEffectsProvider);
          return ref
              .read(effectSettingProvider(output.routeId).notifier)
              .set(next.withEffect(effect, enabled: on));
        }),
        onOutput: () => unawaited(
          context.push(ShellScreens.outputDevice.locationUnder(base)),
        ),
      ),
    );
  }
}
