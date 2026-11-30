/// When a play of a track counts in the history and play counts (WI-025):
/// once 30 s or half the track has been heard, whichever comes first. Time
/// heard, not position: a seek forward does not count as listening. Pure
/// Dart.
abstract final class PlayCountRule {
  /// A play counts after at most this much listening.
  static const maxListen = Duration(seconds: 30);

  /// How much of a track of [length] must be heard for a play to count:
  /// [maxListen], or half the track when that is shorter. Unknown (or zero)
  /// length: [maxListen].
  static Duration thresholdFor(Duration? length) {
    if (length == null || length <= Duration.zero) return maxListen;
    final half = Duration(microseconds: length.inMicroseconds ~/ 2);
    return half < maxListen ? half : maxListen;
  }

  /// Whether a play of a track of [length] counts after [listened].
  static bool counts(Duration listened, Duration? length) =>
      listened >= thresholdFor(length);
}
