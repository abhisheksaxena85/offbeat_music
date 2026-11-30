/// How far the current item has played, for the seek bar and time labels
/// (the `playbackPositionProvider`, WI-025). Pure Dart.
final class PlaybackProgress {
  const PlaybackProgress({
    this.position = Duration.zero,
    this.duration,
    this.buffered = Duration.zero,
  });

  /// Nothing loaded.
  static const none = PlaybackProgress();

  /// How often the position moves on screen while playing: often enough for
  /// a seek bar to look smooth and a time label to change on the second, far
  /// below the screen's frame rate.
  static const uiTick = Duration(milliseconds: 200);

  final Duration position;

  /// Length of the current item, or null while unknown.
  final Duration? duration;
  final Duration buffered;

  /// [position] as a share of [duration] from 0 to 1, or null while the
  /// length is unknown (or zero).
  double? get fraction {
    final length = duration;
    if (length == null || length <= Duration.zero) return null;
    return (position.inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);
  }

  /// The position at [now] of playback that was at [updatePosition] at
  /// [updateTime]. It moves on only while [advancing] (playing and ready),
  /// at [speed], and stays between zero and [duration] (when known).
  static Duration estimate({
    required Duration updatePosition,
    required DateTime updateTime,
    required DateTime now,
    required bool advancing,
    double speed = 1,
    Duration? duration,
  }) {
    var position = updatePosition;
    if (advancing) {
      final elapsed = now.difference(updateTime);
      if (elapsed > Duration.zero) {
        position += Duration(
          microseconds: (elapsed.inMicroseconds * speed).round(),
        );
      }
    }
    if (position < Duration.zero) return Duration.zero;
    if (duration != null && position > duration) return duration;
    return position;
  }

  @override
  bool operator ==(Object other) =>
      other is PlaybackProgress &&
      other.position == position &&
      other.duration == duration &&
      other.buffered == buffered;

  @override
  int get hashCode => Object.hash(position, duration, buffered);

  @override
  String toString() =>
      'PlaybackProgress($position of $duration, buffered: $buffered)';
}
