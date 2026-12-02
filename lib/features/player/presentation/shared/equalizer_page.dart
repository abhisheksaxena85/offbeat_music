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
import '../../data/equalizer_providers.dart';
import '../../domain/audio_output.dart';
import '../../domain/eq_band_mapping.dart';
import '../studio/studio_equalizer_view.dart';
import '../studio/studio_now_playing_view.dart';
import 'equalizer_controller.dart';

/// The Equalizer (S-50, Studio only; WI-041): the settings of the output
/// music plays to now ("Saved for …", kept per output, WI-021), on the
/// device's bands ([equalizerMappingProvider]; the designed seven until
/// the player has loaded audio once). Every change is stored at once;
/// [equalizerSyncProvider] plays it.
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
      ),
      actions: EqualizerActions(
        onBack: () => context.pop(),
        onEnabled: (on) => store(eqWithEnabled(eq, on)),
        onPreset: (preset) => store(eqWithPreset(preset)),
        onSlot: (slot, gain) => store(eqWithSlot(eq, mapping, slot, gain)),
        onReset: () => store(eqReset(eq)),
        onOutput: () => unawaited(
          context.push(ShellScreens.outputDevice.locationUnder(base)),
        ),
      ),
    );
  }
}
