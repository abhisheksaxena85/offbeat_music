import 'dart:async';

import 'package:offbeat_music/features/player/data/playback_providers.dart';

/// A [PlaybackClock] whose time and periodic timers the test moves
/// ([elapse]), for the position provider (WI-025). Nothing fires on its own.
final class FakePlaybackClock {
  FakePlaybackClock([DateTime? start])
    : now = start ?? DateTime.utc(2026, 12, 1, 9);

  /// The current time.
  DateTime now;

  final _timers = <_FakePeriodicTimer>[];

  /// The clock to override `playbackClockProvider` with.
  PlaybackClock get clock => PlaybackClock(now: () => now, periodic: _periodic);

  /// Periodic timers neither cancelled nor finished.
  int get active => _timers.where((t) => t.isActive).length;

  /// Every period a timer was started with, in order.
  final periods = <Duration>[];

  Timer _periodic(Duration period, void Function(Timer) tick) {
    periods.add(period);
    final timer = _FakePeriodicTimer(now.add(period), period, tick);
    _timers.add(timer);
    return timer;
  }

  /// Moves the time on by [by], firing each periodic timer at every period
  /// that falls due on the way, in time order.
  void elapse(Duration by) {
    final end = now.add(by);
    while (true) {
      final due =
          _timers.where((t) => t.isActive && !t.due.isAfter(end)).toList()
            ..sort((a, b) => a.due.compareTo(b.due));
      if (due.isEmpty) break;
      final timer = due.first;
      now = timer.due;
      timer.fire();
    }
    now = end;
  }
}

final class _FakePeriodicTimer implements Timer {
  _FakePeriodicTimer(this.due, this.period, this._tick);

  DateTime due;
  final Duration period;
  final void Function(Timer) _tick;
  bool _active = true;
  int _ticks = 0;

  @override
  bool get isActive => _active;

  @override
  int get tick => _ticks;

  @override
  void cancel() => _active = false;

  void fire() {
    _ticks++;
    due = due.add(period);
    _tick(this);
  }
}
