/// The sleep timer (S-36, WI-038): off, counting down to a time, or
/// waiting for the end of the current track.
sealed class SleepTimerState {
  const SleepTimerState();
}

/// No timer set.
final class SleepTimerOff extends SleepTimerState {
  const SleepTimerOff();

  @override
  bool operator ==(Object other) => other is SleepTimerOff;

  @override
  int get hashCode => (SleepTimerOff).hashCode;

  @override
  String toString() => 'SleepTimerOff()';
}

/// Music stops at [endsAt]; it was set for [length]. With [fadeOut] the
/// volume goes down over the last `SleepTimer.fadeLength` (Studio).
final class SleepTimerCountdown extends SleepTimerState {
  const SleepTimerCountdown({
    required this.endsAt,
    required this.length,
    this.fadeOut = false,
  });

  final DateTime endsAt;
  final Duration length;
  final bool fadeOut;

  /// The time left at [now]; never below zero.
  Duration remainingAt(DateTime now) {
    final left = endsAt.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  SleepTimerCountdown copyWith({bool? fadeOut}) => SleepTimerCountdown(
    endsAt: endsAt,
    length: length,
    fadeOut: fadeOut ?? this.fadeOut,
  );

  @override
  bool operator ==(Object other) =>
      other is SleepTimerCountdown &&
      other.endsAt == endsAt &&
      other.length == length &&
      other.fadeOut == fadeOut;

  @override
  int get hashCode => Object.hash(endsAt, length, fadeOut);

  @override
  String toString() =>
      'SleepTimerCountdown(endsAt: $endsAt, length: $length, '
      'fadeOut: $fadeOut)';
}

/// Music stops when the current track ends ("When this track ends").
final class SleepTimerEndOfTrack extends SleepTimerState {
  const SleepTimerEndOfTrack();

  @override
  bool operator ==(Object other) => other is SleepTimerEndOfTrack;

  @override
  int get hashCode => (SleepTimerEndOfTrack).hashCode;

  @override
  String toString() => 'SleepTimerEndOfTrack()';
}
