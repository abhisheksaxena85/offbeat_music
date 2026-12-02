import 'package:just_audio/just_audio.dart';

import '../domain/eq_band_mapping.dart';

/// The app's [DeviceEqualizer]: just_audio's [AndroidEqualizer] (ADR-006,
/// WI-041), in the audio pipeline of the player `JustAudioEngine` wraps
/// (`audio_startup.dart` hands the same instance to both).
///
/// just_audio learns the device's bands when the player first loads audio;
/// until then [info] waits. Gains set later are kept by just_audio and sent
/// again when the player reconnects.
final class AndroidDeviceEqualizer implements DeviceEqualizer {
  AndroidDeviceEqualizer([AndroidEqualizer? equalizer])
    : effect = equalizer ?? AndroidEqualizer();

  /// The effect to put in the player's `AudioPipeline`.
  final AndroidEqualizer effect;

  @override
  Future<DeviceEqualizerInfo> get info async => infoOf(await effect.parameters);

  @override
  Future<void> setEnabled(bool enabled) => effect.setEnabled(enabled);

  @override
  Future<void> setGains(List<double> gainsDb) async {
    final bands = (await effect.parameters).bands;
    if (gainsDb.length != bands.length) {
      throw ArgumentError.value(
        gainsDb,
        'gainsDb',
        'Needs ${bands.length} values, one per device band',
      );
    }
    for (var i = 0; i < bands.length; i++) {
      await bands[i].setGain(gainsDb[i]);
    }
  }

  /// The device's bands and range from just_audio's [parameters].
  static DeviceEqualizerInfo infoOf(AndroidEqualizerParameters parameters) =>
      DeviceEqualizerInfo(
        bands: [
          for (final band in parameters.bands)
            DeviceEqBand(band.centerFrequency),
        ],
        minDb: parameters.minDecibels,
        maxDb: parameters.maxDecibels,
      );
}
