import 'dart:math' as math;

import '../../library/domain/replay_gain.dart';

/// "Normalise volume" (WI-042, ADR-006): how a song's [ReplayGain] is
/// played.
///
/// The player's volume only turns sound down (just_audio / ExoPlayer cap it
/// at 1.0), so a gain below 0 dB becomes a [volume] below 1 and a gain above
/// 0 dB becomes a [boostDb] for Android's loudness enhancer
/// (`AndroidLoudnessEnhancer`, ADR-006). Pure Dart, unit-tested.
final class NormalisedGain {
  const NormalisedGain({this.volume = 1, this.boostDb = 0})
    : assert(volume > 0 && volume <= 1),
      assert(boostDb >= 0);

  /// Nothing changed: normalise off, or a song without a gain tag.
  static const unity = NormalisedGain();

  /// Linear player volume, above 0 and at most 1.
  final double volume;

  /// Decibels the loudness enhancer adds; 0 = enhancer off.
  final double boostDb;

  @override
  bool operator ==(Object other) =>
      other is NormalisedGain &&
      other.volume == volume &&
      other.boostDb == boostDb;

  @override
  int get hashCode => Object.hash(volume, boostDb);

  @override
  String toString() => 'NormalisedGain(volume: $volume, boost: $boostDb dB)';
}

/// Turns ReplayGain tags into what the player does.
abstract final class Loudness {
  /// The most the loudness enhancer adds, whatever the tag says. A song
  /// without a peak tag cannot be checked for clipping, so a boost is kept
  /// within this; real tags rarely ask for more than a few dB.
  static const maxBoostDb = 12.0;

  /// The quietest a gain may make a song (−40 dB), so a broken tag cannot
  /// silence it.
  static const minVolume = 0.01;

  /// What to play [gain] with.
  ///
  /// - The album gain when [preferAlbum] (an album played in order keeps
  ///   its quiet and loud songs as mastered), else the track gain; the other
  ///   one when the preferred one is missing, with its own peak.
  /// - Clipping protection: when the chosen value has a peak, the gain is
  ///   lowered so that peak × gain stays at or below full scale (1.0).
  /// - No gain tag (or [gain] null): [NormalisedGain.unity].
  static NormalisedGain of(ReplayGain? gain, {bool preferAlbum = false}) {
    if (gain == null) return NormalisedGain.unity;
    final track = (gain.trackGainDb, gain.trackPeak);
    final album = (gain.albumGainDb, gain.albumPeak);
    final (db, peak) = switch ((preferAlbum ? album : track).$1) {
      null => preferAlbum ? track : album,
      _ => preferAlbum ? album : track,
    };
    if (db == null) return NormalisedGain.unity;

    var linear = ReplayGain.linearOf(db);
    if (peak != null && peak > 0) linear = math.min(linear, 1 / peak);
    if (linear <= 1) {
      return NormalisedGain(volume: math.max(linear, minVolume));
    }
    final boost = math.min(ReplayGain.dbOf(linear), maxBoostDb);
    return NormalisedGain(boostDb: boost);
  }
}

/// The device's loudness enhancer as the handler drives it (ADR-006:
/// Android's `AndroidLoudnessEnhancer` in the player's audio pipeline, a
/// fake in tests): it adds the [NormalisedGain.boostDb] the player's volume
/// cannot. Pure Dart: no plugin types cross this interface.
abstract interface class DeviceLoudness {
  /// Adds [db] decibels (at least 0); 0 turns the enhancer off, so the
  /// sound passes unchanged.
  Future<void> setBoost(double db);
}
