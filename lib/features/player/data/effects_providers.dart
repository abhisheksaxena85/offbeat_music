import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../settings/data/settings_providers.dart';
import '../../settings/domain/effect_settings.dart';
import '../domain/sound_effects.dart';
import 'audio_providers.dart';
import 'channel_system_mono.dart';
import 'equalizer_providers.dart';

part 'effects_providers.g.dart';

// Bass boost and Wider stereo (WI-058, ADR-011). Like the equalizer they
// are kept per output route (`effectSettingProvider(routeId)`) and follow
// the output music plays to now; [effectsSyncProvider], started with
// `equalizerSyncProvider` at start-up, plays them on both players.

/// The effects this phone can play: S-50 shows a switch only for these.
/// None when the phone cannot be asked (logged).
@Riverpod(keepAlive: true)
Future<Set<SoundEffect>> availableEffects(Ref ref) async {
  try {
    return await ref.watch(audioHandlerProvider).availableEffects;
  } on Object catch (error) {
    debugPrint('Effects not available: $error');
    return const {};
  }
}

/// The effect switches of the output music plays to now.
@riverpod
EffectSettings currentEffects(Ref ref) => ref.watch(
  effectSettingProvider(ref.watch(equalizerOutputProvider).routeId),
);

/// Plays the current output's effects on the device, now and on every
/// change of the switches or of the output, for the life of the app. A
/// change the device refuses is logged; the next one tries again. Listens
/// through the container, as `equalizerSyncProvider` does.
@Riverpod(keepAlive: true)
void effectsSync(Ref ref) {
  final handler = ref.watch(audioHandlerProvider);
  final subscription = ref.container.listen<EffectSettings>(
    currentEffectsProvider,
    (_, settings) {
      unawaited(
        handler.applyEffects(settings.on).catchError((Object error) {
          debugPrint('Effects not applied: $error');
        }),
      );
    },
    fireImmediately: true,
  );
  ref.onDispose(subscription.close);
}

/// The phone's Mono audio (S-51, ADR-011).
@Riverpod(keepAlive: true)
SystemMono systemMono(Ref ref) => ChannelSystemMono();

/// Whether the phone's Mono audio is on; null when the phone does not tell
/// (or cannot be asked). S-51 reads it again when the app comes back from
/// Accessibility settings (invalidate it).
@riverpod
Future<bool?> monoAudio(Ref ref) async {
  try {
    return await ref.watch(systemMonoProvider).isOn;
  } on Object catch (error) {
    debugPrint('Mono audio not read: $error');
    return null;
  }
}
