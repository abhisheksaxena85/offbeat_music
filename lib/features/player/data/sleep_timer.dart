import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../domain/sleep_timer_state.dart';

/// The sleep timer (S-36, WI-038). `OffbeatAudioHandler` owns one, so it
/// runs wherever the handler runs: on with the app in the background or the
/// screen off, as long as the playback service keeps the process alive.
///
/// - [start]: pauses after a length; with fade-out (Studio) the volume
///   goes down to nothing over the last [fadeLength], in [fadeStep]s, and
///   is back to full after the pause.
/// - [stopAtEndOfTrack]: pauses when the current track ends: just before
///   its end, by its remaining time (also with repeat one), or at the
///   latest when the player moves to another track or the queue completes
///   (then back at the start of the new track).
/// - [cancel]: turns it off (the volume back to full).
final class SleepTimer {
  SleepTimer({
    required this._playbackStates,
    required this._playbackState,
    required this._trackLength,
    required this._pause,
    required this._seek,
    required this._setVolume,
    Timer Function(Duration, void Function())? timer,
    DateTime Function()? now,
  }) : _startTimer = timer ?? Timer.new,
       _now = now ?? DateTime.now;

  /// How long fade-out lowers the volume before the end.
  static const fadeLength = Duration(seconds: 30);

  /// How often fade-out lowers it.
  static const fadeStep = Duration(milliseconds: 500);

  final Stream<PlaybackState> _playbackStates;
  final PlaybackState Function() _playbackState;
  final Duration? Function() _trackLength;
  final Future<void> Function() _pause;
  final Future<void> Function(Duration position) _seek;
  final Future<void> Function(double volume) _setVolume;
  final Timer Function(Duration, void Function()) _startTimer;
  final DateTime Function() _now;

  final _states = StreamController<SleepTimerState>.broadcast();
  SleepTimerState _state = const SleepTimerOff();
  Timer? _timer;
  StreamSubscription<PlaybackState>? _watch;
  int? _trackIndex;
  bool _faded = false;

  /// The timer now.
  SleepTimerState get state => _state;

  /// Each change of [state].
  Stream<SleepTimerState> get states => _states.stream;

  /// The time now, as the timer reads it.
  DateTime now() => _now();

  /// Pauses after [length] (replacing any timer); with [fadeOut], lowers
  /// the volume over the last [fadeLength].
  void start(Duration length, {bool fadeOut = false}) {
    if (length <= Duration.zero) {
      throw ArgumentError.value(length, 'length', 'must be positive');
    }
    _clear();
    _set(
      SleepTimerCountdown(
        endsAt: _now().add(length),
        length: length,
        fadeOut: fadeOut,
      ),
    );
    _schedule();
  }

  /// Turns fade-out on or off for the running countdown (Studio's switch).
  void setFadeOut(bool fadeOut) {
    final state = _state;
    if (state is! SleepTimerCountdown || state.fadeOut == fadeOut) return;
    _timer?.cancel();
    _set(state.copyWith(fadeOut: fadeOut));
    if (!fadeOut) _restoreVolume();
    _schedule();
  }

  /// Pauses when the current track ends (replacing any timer).
  void stopAtEndOfTrack() {
    _clear();
    _set(const SleepTimerEndOfTrack());
    _trackIndex = _playbackState().queueIndex;
    _watch = _playbackStates.listen(_onPlayback);
    _onPlayback(_playbackState());
  }

  /// Turns the timer off; the volume goes back to full.
  Future<void> cancel() async {
    final faded = _faded;
    _clear();
    _set(const SleepTimerOff());
    if (faded) await _setVolume(1);
  }

  Future<void> dispose() async {
    _clear();
    await _states.close();
  }

  void _schedule() {
    final state = _state;
    if (state is! SleepTimerCountdown) return;
    final left = state.remainingAt(_now());
    if (left == Duration.zero) {
      unawaited(_finish());
      return;
    }
    if (!state.fadeOut) {
      _timer = _startTimer(left, () => unawaited(_finish()));
      return;
    }
    if (left > fadeLength) {
      _timer = _startTimer(left - fadeLength, _schedule);
      return;
    }
    _faded = true;
    unawaited(_setVolume(left.inMicroseconds / fadeLength.inMicroseconds));
    _timer = _startTimer(left < fadeStep ? left : fadeStep, _schedule);
  }

  void _onPlayback(PlaybackState playback) {
    if (_state is! SleepTimerEndOfTrack) return;
    final index = playback.queueIndex;
    final moved = index != _trackIndex && _trackIndex != null;
    if (moved || playback.processingState == AudioProcessingState.completed) {
      unawaited(_finish(toStart: moved && index != null));
      return;
    }
    _trackIndex ??= index;
    _timer?.cancel();
    _timer = null;
    final length = _trackLength();
    if (!playback.playing || length == null || index == null) return;
    final speed = playback.speed <= 0 ? 1.0 : playback.speed;
    final played =
        playback.updatePosition +
        _now().difference(playback.updateTime) * speed;
    final left = (length - played) * (1 / speed);
    _timer = _startTimer(
      left.isNegative ? Duration.zero : left,
      () => unawaited(_finish()),
    );
  }

  /// Pauses and turns the timer off. [toStart]: the player already moved
  /// to the next track, which goes back to its start.
  Future<void> _finish({bool toStart = false}) async {
    final faded = _faded;
    _clear();
    _set(const SleepTimerOff());
    await _pause();
    if (toStart) await _seek(Duration.zero);
    if (faded) await _setVolume(1);
  }

  void _restoreVolume() {
    if (!_faded) return;
    _faded = false;
    unawaited(_setVolume(1));
  }

  void _clear() {
    _timer?.cancel();
    _timer = null;
    unawaited(_watch?.cancel());
    _watch = null;
    _trackIndex = null;
    _faded = false;
  }

  void _set(SleepTimerState state) {
    if (state == _state) return;
    _state = state;
    if (!_states.isClosed) _states.add(state);
  }
}
