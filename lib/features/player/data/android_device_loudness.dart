import 'package:just_audio/just_audio.dart';

import '../domain/loudness.dart';

/// The app's [DeviceLoudness]: just_audio's [AndroidLoudnessEnhancer]
/// (ADR-006, WI-042), in the audio pipeline of the player `JustAudioEngine`
/// wraps (`audio_startup.dart` hands the same instance to both). just_audio
/// keeps the target gain and the on / off state and sends them again when
/// the player reconnects.
final class AndroidDeviceLoudness implements DeviceLoudness {
  AndroidDeviceLoudness([AndroidLoudnessEnhancer? enhancer])
    : effect = enhancer ?? AndroidLoudnessEnhancer();

  /// The effect to put in the player's `AudioPipeline`.
  final AndroidLoudnessEnhancer effect;

  @override
  Future<void> setBoost(double db) async {
    if (db < 0 || db.isNaN) {
      throw ArgumentError.value(db, 'db', 'Must be 0 or more');
    }
    if (db == 0) {
      await effect.setEnabled(false);
      return;
    }
    await effect.setTargetGain(db);
    await effect.setEnabled(true);
  }
}
