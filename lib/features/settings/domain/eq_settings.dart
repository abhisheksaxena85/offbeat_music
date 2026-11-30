import 'package:flutter/foundation.dart' show listEquals;

import '../../player/domain/eq_preset.dart';

/// Equalizer state of one output route (S-50, "Saved for Studio Buds"): on or
/// off, the preset picked, and the gain of each band. Remembered per route
/// id (WI-041 reads the id from `audio_session`).
///
/// [gainsDb] is stored with the preset id, so a custom curve keeps its sound
/// and a deleted user preset does not change what plays.
final class EqSettings {
  /// Throws [ArgumentError] unless [gainsDb] has `EqPreset.bandCount` finite
  /// values within ±`EqPreset.maxGainDb`, and [presetId] is null or not
  /// empty.
  EqSettings({
    required this.enabled,
    required this.presetId,
    required List<double> gainsDb,
  }) : gainsDb = List.unmodifiable(gainsDb) {
    if (presetId != null && presetId!.isEmpty) {
      throw ArgumentError.value(presetId, 'presetId', 'Must not be empty');
    }
    if (gainsDb.length != EqPreset.bandCount) {
      throw ArgumentError.value(
        gainsDb,
        'gainsDb',
        'Needs ${EqPreset.bandCount} values, one per band',
      );
    }
    for (final gain in gainsDb) {
      if (!gain.isFinite || gain.abs() > EqPreset.maxGainDb) {
        throw ArgumentError.value(
          gainsDb,
          'gainsDb',
          'Each value must be within ±${EqPreset.maxGainDb} dB',
        );
      }
    }
  }

  /// [preset] picked, with its gains.
  factory EqSettings.preset(EqPreset preset, {required bool enabled}) =>
      EqSettings(
        enabled: enabled,
        presetId: preset.id,
        gainsDb: preset.gainsDb,
      );

  /// What a route has until the person changes it: off, Flat (owner decision
  /// 2026-11-30; the Warm drawn on `B-S50-Equalizer` is sample data, and
  /// Simple has no Equalizer screen to turn a default curve off).
  static final EqSettings initial = EqSettings.preset(
    EqPreset.builtIns.firstWhere((preset) => preset.id == 'flat'),
    enabled: false,
  );

  final bool enabled;

  /// Id of the picked `EqPreset`, or null for a curve set band by band.
  final String? presetId;

  /// Gain per band in decibels, low to high (`EqPreset.bandFrequenciesHz`);
  /// unmodifiable.
  final List<double> gainsDb;

  @override
  bool operator ==(Object other) =>
      other is EqSettings &&
      other.enabled == enabled &&
      other.presetId == presetId &&
      listEquals(other.gainsDb, gainsDb);

  @override
  int get hashCode => Object.hash(enabled, presetId, Object.hashAll(gainsDb));

  @override
  String toString() =>
      'EqSettings(enabled: $enabled, preset: $presetId, '
      'gains: $gainsDb)';
}
