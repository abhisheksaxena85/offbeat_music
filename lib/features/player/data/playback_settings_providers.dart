import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../settings/data/settings_providers.dart';
import 'audio_providers.dart';

part 'playback_settings_providers.g.dart';

/// Plays the stored playback settings (WI-042): speed, "Normalise volume"
/// and "Gapless playback" reach the audio handler now and on every change,
/// from either mode's Settings or the speed tool. Start-up reads it once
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
  ];
  ref.onDispose(() {
    for (final subscription in subscriptions) {
      subscription.close();
    }
  });
}
