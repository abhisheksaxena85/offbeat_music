import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../settings/data/settings_providers.dart';
import '../../settings/domain/eq_settings.dart';
import '../domain/audio_output.dart';
import '../domain/eq_band_mapping.dart';
import 'audio_output_providers.dart';
import 'audio_providers.dart';
import 'effects_providers.dart';

part 'equalizer_providers.g.dart';

// The equalizer for screens and playback (WI-041, ADR-006). Its settings
// are kept per output route (`eqSettingProvider(routeId)`, WI-021); the
// route is the output music plays to now. [equalizerSyncProvider] (read at
// start-up) plays the current route's settings on the device's equalizer.

/// The output the equalizer's settings belong to now: where music plays,
/// the speaker until the first reading (or when outputs cannot be read).
@riverpod
AudioOutput equalizerOutput(Ref ref) =>
    ref.watch(currentAudioOutputProvider).value ?? AudioOutput.speaker;

/// The equalizer settings of the output music plays to now.
@riverpod
EqSettings currentEq(Ref ref) =>
    ref.watch(eqSettingProvider(ref.watch(equalizerOutputProvider).routeId));

/// How the device's equalizer bands sit in the seven-slot layout, once
/// the player has loaded audio for the first time; null when there is no
/// device equalizer. Screens show [EqBandMapping.design] until then.
@Riverpod(keepAlive: true)
Future<EqBandMapping?> equalizerMapping(Ref ref) async =>
    ref.watch(audioHandlerProvider).equalizerMapping;

/// Plays the current output's equalizer settings on the device's
/// equalizer, now and on every change of the settings or of the output
/// (headphones in, speaker again). Start-up reads it once; it then runs for
/// the life of the app. A change the device refuses is logged; the next one
/// tries again.
///
/// It listens through the container, not `ref.listen`: Riverpod pauses a
/// provider's own listeners while nothing listens to it, and after S-01
/// nothing listens to start-up's `appReady`.
///
/// It also starts [effectsSyncProvider] (WI-058): Bass boost and Wider
/// stereo are the equalizer's switches and start with it, before playback.
@Riverpod(keepAlive: true)
void equalizerSync(Ref ref) {
  ref.watch(effectsSyncProvider);
  final handler = ref.watch(audioHandlerProvider);
  if (!handler.hasEqualizer) return;
  final subscription = ref.container.listen<EqSettings>(currentEqProvider, (
    _,
    settings,
  ) {
    unawaited(
      handler.applyEqualizer(settings).catchError((Object error) {
        debugPrint('Equalizer not applied: $error');
      }),
    );
  }, fireImmediately: true);
  ref.onDispose(subscription.close);
}
