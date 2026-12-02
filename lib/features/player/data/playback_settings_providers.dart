import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../settings/data/settings_providers.dart';
import '../../settings/domain/settings_repository.dart' show SettingsDefaults;
import '../../settings/domain/settings_values.dart';
import 'audio_providers.dart';

part 'playback_settings_providers.g.dart';

/// Plays the stored playback settings (WI-042): speed, "Normalise volume"
/// and "Gapless playback" reach the audio handler now and on every change,
/// from either mode's Settings or the speed tool. Crossfade (WI-043) too:
/// off, or on with the stored length (S-51's slider) in Studio and the
/// default length ([SettingsDefaults.crossfadeSeconds], 6 s) in Simple,
/// whose S-60 switch has no length. Start-up reads it once
/// (`appReady`, beside `equalizerSyncProvider`); it then runs for the life
/// of the app. A change the player refuses is logged; the next one tries
/// again.
///
/// It listens through the container, not `ref.listen`, for the reason
/// `equalizerSyncProvider` gives (nothing listens to `appReady` after S-01).
@Riverpod(keepAlive: true)
void playbackSettingsSync(Ref ref) {
  final handler = ref.watch(audioHandlerProvider);
  void apply(String what, Future<void> change) {
    unawaited(
      change.catchError((Object error) {
        debugPrint('$what not applied: $error');
      }),
    );
  }

  Duration? crossfade() {
    final settings = ref.container;
    if (!settings.read(crossfadeEnabledSettingProvider)) return null;
    final seconds = settings.read(appModeSettingProvider) == AppMode.simple
        ? SettingsDefaults.crossfadeSeconds
        : settings.read(crossfadeSecondsSettingProvider);
    return Duration(seconds: seconds);
  }

  void applyCrossfade() =>
      apply('Crossfade', handler.setCrossfade(crossfade()));

  final subscriptions = [
    ref.container.listen<double>(
      playbackSpeedSettingProvider,
      (_, speed) => apply('Playback speed', handler.setSpeed(speed)),
      fireImmediately: true,
    ),
    ref.container.listen<bool>(
      normaliseVolumeSettingProvider,
      (_, on) => apply('Normalise volume', handler.setNormaliseVolume(on)),
      fireImmediately: true,
    ),
    ref.container.listen<bool>(
      gaplessSettingProvider,
      (_, on) => apply('Gapless playback', handler.setGapless(on)),
      fireImmediately: true,
    ),
    ref.container.listen<bool>(
      crossfadeEnabledSettingProvider,
      (_, _) => applyCrossfade(),
      fireImmediately: true,
    ),
    ref.container.listen<int>(
      crossfadeSecondsSettingProvider,
      (_, _) => applyCrossfade(),
    ),
    ref.container.listen<AppMode?>(
      appModeSettingProvider,
      (_, _) => applyCrossfade(),
    ),
  ];
  ref.onDispose(() {
    for (final subscription in subscriptions) {
      subscription.close();
    }
  });
}
