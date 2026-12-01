import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../history/domain/play_source.dart';
import '../../library/domain/media_id.dart';
import '../domain/playback_progress.dart';
import '../domain/playback_session.dart';
import '../domain/repeat_mode.dart';
import 'offbeat_audio_handler.dart';
import 'playback_providers.dart';
import 'queue_controls.dart';

/// Keeps the stored [PlaybackSession] up to date while the app runs
/// (WI-025), so a relaunch after the app was killed finds the queue, the
/// current track and about where it was.
///
/// - A new queue, an edit, or a change of shuffle, repeat, the shuffled
///   order or where the queue was started from (WI-055): the whole session
///   is written.
/// - Another current track: its index and position are written.
/// - Paused, stopped or sought while not playing: the position is written.
/// - While playing: the position is written every [saveEvery], so a kill
///   loses at most that much.
/// - The queue emptied: the stored session is cleared.
///
/// Writes run one at a time, in order; a failed write is retried with the
/// next change (best effort: the music never waits for the database).
final class PlaybackSessionKeeper {
  PlaybackSessionKeeper(
    this._handler,
    this._sessions, {
    required this._clock,
    this.saveEvery = defaultSaveEvery,
  });

  /// How often the position is written while playing.
  static const defaultSaveEvery = Duration(seconds: 10);

  final OffbeatAudioHandler _handler;
  final PlaybackSessionRepository _sessions;
  final PlaybackClock _clock;
  final Duration saveEvery;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _ticker;
  Future<void> _writes = Future<void>.value();

  /// What the last full write stored; null forces a full write. Starts as
  /// "empty", so an empty queue at start writes nothing: a keeper started
  /// before the restore never clears the session it is about to restore.
  _Shape? _saved = _Shape.empty;
  int? _savedIndex;
  Duration? _savedPosition;

  /// Starts following the handler.
  void start() {
    _subscriptions
      ..add(_handler.queue.listen((_) => _onChange()))
      ..add(_handler.playbackState.listen((_) => _onChange()));
  }

  /// Completes when every write asked for so far is done.
  Future<void> flush() => _writes;

  /// Stops following the handler; writes already asked for still finish.
  Future<void> dispose() async {
    _ticker?.cancel();
    _ticker = null;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    await flush();
  }

  void _onChange() {
    final items = _handler.queue.value;
    final state = _handler.playbackState.value;
    final advancing =
        state.playing && state.processingState == AudioProcessingState.ready;
    _tickWhile(advancing);

    if (items.isEmpty) {
      if (_saved != _Shape.empty) {
        _saved = _Shape.empty;
        _savedIndex = null;
        _write(_sessions.clear, onError: () => _saved = null);
      }
      return;
    }
    final shuffle = state.shuffleMode != AudioServiceShuffleMode.none;
    final shape = _Shape(
      [for (final item in items) item.id],
      shuffle ? List.of(_handler.playOrder) : null,
      shuffle,
      repeatModeOf(state.repeatMode),
      _handler.queueSource,
    );
    final index = state.queueIndex;
    final position = _positionNow();
    if (shape != _saved) {
      _saved = shape;
      _savedIndex = index;
      _savedPosition = position;
      final session = PlaybackSession(
        trackIds: [for (final id in shape.ids) MediaId.parse(id)],
        playOrder: shape.order,
        currentIndex: index,
        position: position,
        shuffle: shuffle,
        repeat: shape.repeat!,
        source: shape.source,
        savedAt: _clock.now(),
      );
      _write(() => _sessions.save(session), onError: () => _saved = null);
    } else if (index != _savedIndex ||
        (!advancing && position != _savedPosition)) {
      _savePlace(index, position);
    }
  }

  void _tickWhile(bool advancing) {
    if (!advancing) {
      _ticker?.cancel();
      _ticker = null;
    } else {
      _ticker ??= _clock.periodic(
        saveEvery,
        (_) =>
            _savePlace(_handler.playbackState.value.queueIndex, _positionNow()),
      );
    }
  }

  void _savePlace(int? index, Duration position) {
    _savedIndex = index;
    _savedPosition = position;
    final at = _clock.now();
    _write(
      () => _sessions.savePlace(
        currentIndex: index,
        position: position,
        savedAt: at,
      ),
    );
  }

  Duration _positionNow() {
    final state = _handler.playbackState.value;
    return PlaybackProgress.estimate(
      updatePosition: state.updatePosition,
      updateTime: state.updateTime,
      now: _clock.now(),
      advancing:
          state.playing && state.processingState == AudioProcessingState.ready,
      speed: state.speed,
      duration: _handler.mediaItem.value?.duration,
    );
  }

  void _write(Future<void> Function() write, {void Function()? onError}) {
    _writes = _writes.then(
      (_) => write().catchError((Object _) {
        // Best effort: the next change writes the whole session again.
        onError?.call();
      }),
    );
  }
}

/// What a full write stores besides the place in it.
final class _Shape {
  const _Shape(this.ids, this.order, this.shuffle, this.repeat, this.source);

  static const empty = _Shape([], null, false, null, PlaySource.other);

  final List<String> ids;
  final List<int>? order;
  final bool shuffle;
  final RepeatMode? repeat;
  final PlaySource source;

  @override
  bool operator ==(Object other) =>
      other is _Shape &&
      other.shuffle == shuffle &&
      other.repeat == repeat &&
      other.source == source &&
      listEquals(other.ids, ids) &&
      listEquals(other.order, order);

  @override
  int get hashCode => Object.hash(
    shuffle,
    repeat,
    source,
    Object.hashAll(ids),
    order == null ? null : Object.hashAll(order!),
  );
}

/// Restores the stored [PlaybackSession] at launch (WI-025): the same
/// queue, current track and position, shuffle order, repeat and source
/// (WI-055), paused.
final class PlaybackSessionRestorer {
  PlaybackSessionRestorer(this._handler, this._sessions, this._controls);

  final OffbeatAudioHandler _handler;
  final PlaybackSessionRepository _sessions;
  final QueueControls _controls;

  /// Restores the session, paused. Tracks no longer in the library are left
  /// out (and files that cannot be opened, by the handler); when the
  /// current track is one of them, the queue stops at the start of the next
  /// one in play order. Returns whether anything was restored.
  Future<bool> restore() async {
    final session = await _sessions.load();
    if (session == null || session.trackIds.isEmpty) return false;
    final count = session.trackIds.length;
    final found = await _controls.tracksFor(session.trackIds);
    if (found.isEmpty) return false;
    final newIndex = {for (var k = 0; k < found.length; k++) found[k].$1: k};

    final given = session.playOrder;
    final order = given != null && _isOrderOf(given, count)
        ? given
        : [for (var i = 0; i < count; i++) i];
    final current = session.currentIndex;
    var start = 0;
    var position = Duration.zero;
    if (current != null && newIndex.containsKey(current)) {
      start = newIndex[current]!;
      position = session.position;
    } else if (current != null && order.contains(current)) {
      // The current track is gone: the next one left, in play order.
      final at = order.indexOf(current);
      for (var step = 1; step < count; step++) {
        final next = newIndex[order[(at + step) % count]];
        if (next != null) {
          start = next;
          break;
        }
      }
    }

    await _handler.setRepeatMode(switch (session.repeat) {
      RepeatMode.off => AudioServiceRepeatMode.none,
      RepeatMode.all => AudioServiceRepeatMode.all,
      RepeatMode.one => AudioServiceRepeatMode.one,
    });
    await _handler.setShuffleMode(
      session.shuffle
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
    );
    await _handler.setQueue(
      await _controls.itemsFor([for (final (_, track) in found) track]),
      startIndex: start,
      startPosition: position,
      playOrder: session.shuffle ? [for (final i in order) ?newIndex[i]] : null,
      source: session.source,
    );
    return _handler.queue.value.isNotEmpty;
  }

  static bool _isOrderOf(List<int> order, int length) =>
      order.length == length &&
      order.every((i) => i >= 0 && i < length) &&
      order.toSet().length == length;
}
