import 'dart:async';

/// Timers that run on a clock the test moves ([elapse]), for code that
/// takes a timer factory (`OffbeatAudioHandler(timer: timers.start)`,
/// BUG-002). Nothing fires on its own.
final class FakeTimers {
  Duration _now = Duration.zero;
  final _pending = <_FakeTimer>[];

  /// The time since the timers were created.
  Duration get now => _now;

  /// Every timer started so far, with the time it was started at.
  final started = <Duration>[];

  /// Timers that have neither fired nor been cancelled.
  int get active => _pending.where((t) => t.isActive).length;

  /// A one-shot timer, as `Timer.new`.
  Timer start(Duration duration, void Function() callback) {
    started.add(_now);
    final timer = _FakeTimer(_now + duration, callback);
    _pending.add(timer);
    return timer;
  }

  /// Moves the clock on by [by], firing every timer that falls due on the
  /// way, in order, each followed by the microtasks and events it caused.
  Future<void> elapse(Duration by) async {
    final end = _now + by;
    while (true) {
      final due = _pending.where((t) => t.isActive && t.due <= end).toList()
        ..sort((a, b) => a.due.compareTo(b.due));
      if (due.isEmpty) break;
      final timer = due.first;
      _now = timer.due;
      _pending.remove(timer);
      timer.fire();
      await _settle();
    }
    _now = end;
    await _settle();
  }

  static Future<void> _settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}

final class _FakeTimer implements Timer {
  _FakeTimer(this.due, this._callback);

  final Duration due;
  final void Function() _callback;
  bool _active = true;

  @override
  bool get isActive => _active;

  @override
  int get tick => _active ? 0 : 1;

  @override
  void cancel() => _active = false;

  void fire() {
    if (!_active) return;
    _active = false;
    _callback();
  }
}
