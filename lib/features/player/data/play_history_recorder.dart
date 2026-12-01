import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../history/domain/play_count_rule.dart';
import '../../history/domain/play_event.dart';
import '../../history/domain/play_event_repository.dart';
import '../../history/domain/play_source.dart';
import '../../library/domain/media_id.dart';
import '../domain/playback_progress.dart';
import 'offbeat_audio_handler.dart';
import 'playback_providers.dart';

/// Records plays in the history as the music plays (WI-025).
///
/// - A play starts when an item becomes current, or when the same item
///   starts again from its beginning (repeat one, previous restarting it,
///   a seek back to the start after at least [restartFrom] had played).
/// - It counts once the time heard reaches [PlayCountRule.thresholdFor] the
///   item's length (30 s or half the track, whichever comes first). Time
///   heard is time spent playing (and ready) at the playback speed: pauses,
///   buffering and seeks forward do not count.
/// - A counted play is recorded once, with the time the play started and
///   where its queue was started from ([OffbeatAudioHandler.queueSource]
///   when the play started, WI-055); when the play ends its heard time is
///   written to that event (for listening minutes, S-62).
/// - Items whose id is not a library id (`MediaId`) are not recorded.
///
/// Writes run one at a time; a failed record is tried again on the next
/// tick (best effort: the music never waits for the database).
final class PlayHistoryRecorder {
  PlayHistoryRecorder(
    this._handler,
    this._history, {
    required this._clock,
    this.tick = defaultTick,
  });

  /// How often the time heard is checked while playing.
  static const defaultTick = Duration(seconds: 1);

  /// A jump back to at most [restartBelow] after at least [restartFrom] had
  /// played starts a new play of the same item.
  static const restartBelow = Duration(milliseconds: 500);
  static const restartFrom = Duration(seconds: 2);

  final OffbeatAudioHandler _handler;
  final PlayEventRepository _history;
  final PlaybackClock _clock;
  final Duration tick;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _ticker;
  Future<void> _writes = Future<void>.value();
  _Play? _play;
  PlaybackState? _last;

  /// Starts following the handler.
  void start() {
    _subscriptions
      ..add(_handler.playbackState.listen((_) => _onChange()))
      ..add(_handler.mediaItem.listen((_) => _onChange()));
  }

  /// Completes when every write asked for so far is done.
  Future<void> flush() => _writes;

  /// Ends the current play (its heard time is written) and stops following
  /// the handler.
  Future<void> dispose() async {
    _ticker?.cancel();
    _ticker = null;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _accumulate(_clock.now());
    _endPlay();
    await flush();
  }

  void _onChange() {
    final now = _clock.now();
    final state = _handler.playbackState.value;
    final item = _handler.mediaItem.value;
    _accumulate(now);

    final entry = (state.queueIndex, item?.id);
    final previous = _last;
    final playedBefore = previous == null
        ? Duration.zero
        : PlaybackProgress.estimate(
            updatePosition: previous.updatePosition,
            updateTime: previous.updateTime,
            now: now,
            advancing: _advancing(previous),
            speed: previous.speed,
          );
    final play = _play;
    final restarted =
        play != null &&
        play.entry == entry &&
        state.updatePosition <= restartBelow &&
        playedBefore >= restartFrom;
    if (play?.entry != entry || restarted) {
      _endPlay();
      _play = item == null
          ? null
          : _Play(
              entry: entry,
              trackId: MediaId.tryParse(item.id),
              length: item.duration,
              startedAt: now,
              source: _handler.queueSource,
            );
    }
    _last = state;
    final current = _play;
    if (current != null) {
      current
        ..advancing = _advancing(state)
        ..speed = state.speed
        ..lastTick = now;
      _check(current);
    }
    _tickWhile(current?.advancing ?? false);
  }

  static bool _advancing(PlaybackState state) =>
      state.playing && state.processingState == AudioProcessingState.ready;

  void _tickWhile(bool advancing) {
    if (!advancing) {
      _ticker?.cancel();
      _ticker = null;
    } else {
      _ticker ??= _clock.periodic(tick, (_) {
        _accumulate(_clock.now());
        final play = _play;
        if (play != null) _check(play);
      });
    }
  }

  /// Adds the time heard since the last look.
  void _accumulate(DateTime now) {
    final play = _play;
    if (play == null) return;
    if (play.advancing) {
      final elapsed = now.difference(play.lastTick);
      if (elapsed > Duration.zero) {
        play.listened += Duration(
          microseconds: (elapsed.inMicroseconds * play.speed).round(),
        );
      }
    }
    play.lastTick = now;
  }

  /// Records [play] once it counts.
  void _check(_Play play) {
    final trackId = play.trackId;
    if (trackId == null || play.recorded || play.recording) return;
    if (!PlayCountRule.counts(play.listened, play.length)) return;
    play.recording = true;
    final listened = play.listened;
    _write(() async {
      try {
        final event = await _history.record(
          trackId: trackId,
          playedAt: play.startedAt,
          listened: listened,
          source: play.source,
        );
        play
          ..event = event
          ..recorded = true;
      } on Object {
        // Tried again on the next tick.
      } finally {
        play.recording = false;
      }
    });
  }

  /// The current play ends: one last check, then its heard time is written
  /// to its event.
  void _endPlay() {
    final play = _play;
    if (play == null) return;
    play.advancing = false;
    _check(play);
    final listened = play.listened;
    _write(() async {
      final event = play.event;
      if (event == null || event.listened >= listened) return;
      try {
        await _history.update(
          PlayEvent(
            id: event.id,
            trackId: event.trackId,
            playedAt: event.playedAt,
            listened: listened,
            source: event.source,
          ),
        );
      } on Object {
        // Best effort: the play stays counted with its earlier heard time.
      }
    });
    _play = null;
  }

  void _write(Future<void> Function() write) {
    _writes = _writes.then((_) => write());
  }
}

/// One play of one queue entry.
final class _Play {
  _Play({
    required this.entry,
    required this.trackId,
    required this.length,
    required this.startedAt,
    required this.source,
  }) : lastTick = startedAt;

  /// Queue index and item id.
  final (int?, String?) entry;
  final MediaId? trackId;
  final Duration? length;
  final DateTime startedAt;

  /// The queue's source when the play started.
  final PlaySource source;

  Duration listened = Duration.zero;
  DateTime lastTick;
  bool advancing = false;
  double speed = 1;
  bool recording = false;
  bool recorded = false;
  PlayEvent? event;
}
