// A track's waveform for Studio's waveform seek (WI-036, `B-S30`). Pure
// Dart.

/// Makes a track's loudness over time: [count] levels from its start to its
/// end, each the RMS of its share as a fraction of full scale (0–1).
abstract interface class WaveformSource {
  Future<List<double>> levels(Uri track, {required int count});
}

/// What the waveform seek draws: [levels] scaled so the loudest is 1
/// (quiet tracks still show their shape); all zeros stay zeros.
abstract final class Waveforms {
  /// Levels made per track: four per bar of the design's 70.
  static const int levelCount = 280;

  static List<double> normalise(List<double> levels) {
    var loudest = 0.0;
    for (final level in levels) {
      if (level > loudest) loudest = level;
    }
    if (loudest <= 0) return List.filled(levels.length, 0);
    return [for (final level in levels) (level / loudest).clamp(0.0, 1.0)];
  }
}
