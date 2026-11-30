import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../domain/audio_focus.dart';
import '../domain/playback_engine.dart';
import '../domain/source_availability.dart';
import '../domain/transport_rules.dart';
import 'media_items.dart';
import 'playback_failure.dart';

/// The app's audio handler (ADR-006, WI-024): the only code that drives the
/// [PlaybackEngine], and what the UI, the media notification, the lock
/// screen and headset buttons talk to.
///
/// Everything the UI needs comes from the streams of [BaseAudioHandler]:
/// [playbackState] (playing, processing state, position, queue index,
/// repeat, shuffle), [queue] and [mediaItem] (the current item); items that
/// could not be played are reported on [failures].
///
/// - Queue: [setQueue] (with a start item and position), [updateQueue].
///   Items whose file cannot be opened are left out before the queue reaches
///   the engine ([SourceAvailability]; just_audio stalls on a missing file
///   after the first item) and reported on [failures]; [queue] holds the
///   playable items only.
/// - Transport: [play], [pause], [seek], [stop], [skipToNext],
///   [skipToPrevious] (restarts the item after 3 s, see [TransportRules]),
///   [skipToQueueItem], [playFromIndex]. Skips follow the play order
///   (shuffled or not) and wrap around only with repeat all.
/// - Modes: [setRepeatMode] (off, all, one), [setShuffleMode].
/// - Gapless: the engine plays the whole queue as one playlist; the handler
///   issues no command when one item runs into the next.
/// - Failures while playing (a file gone after the queue was set, a file
///   the engine cannot decode): the item is reported on [failures] and
///   skipped (in play order, wrapping with repeat all); when every item has
///   failed in a row, or nothing follows, playback pauses with an error
///   state.
/// - Interruptions ([AudioFocus], Android conventions plus the user's
///   [InterruptionPreferences]): a call or other short interruption pauses
///   and, with "Resume after a call" on, plays again when it ends (only if
///   it was what paused playback); another app taking the audio for good
///   pauses without resuming; a duck request (Android 7 and older; newer
///   versions duck the app themselves) plays at [duckedVolume] until it
///   ends; headphones going away pause, with "Pause when headphones
///   disconnect" on. Play, pause or stop by the user cancel a pending
///   resume.
class OffbeatAudioHandler extends BaseAudioHandler {
  OffbeatAudioHandler(
    this._engine,
    this._availability, {
    required AudioFocus focus,
    required this._preferences,
  }) {
    _subscription = _engine.snapshots.listen(_publish, onError: _onEngineError);
    _focusSubscriptions = [
      focus.interruptions.listen(_onInterruption),
      focus.becomingNoisy.listen((_) => _onBecomingNoisy()),
    ];
    _publish(_engine.snapshot);
  }

  /// Output level while another app's short sound plays over the music
  /// (close to Android's own ducking).
  static const duckedVolume = 0.2;

  final PlaybackEngine _engine;
  final SourceAvailability _availability;
  final InterruptionPreferences _preferences;
  late final StreamSubscription<EngineSnapshot> _subscription;
  late final List<StreamSubscription<Object?>> _focusSubscriptions;

  /// Playback was paused by a short interruption and may resume at its end.
  bool _resumeAfterInterruption = false;
  final _failures = StreamController<PlaybackFailure>.broadcast();

  EngineRepeat _repeat = EngineRepeat.off;
  bool _shuffle = false;

  /// Items that failed one after another, without a playable one between.
  int _failedInARow = 0;

  /// The item whose failure was handled last, until another item loads; a
  /// second report of it is ignored.
  int? _failedIndex;

  /// Items the engine could not play, in the order they failed.
  Stream<PlaybackFailure> get failures => _failures.stream;

  /// Replaces the queue with [items] and stops at [startIndex], at
  /// [startPosition], paused. With shuffle on, the play order starts there.
  ///
  /// Items whose file cannot be opened are left out of [queue] and reported
  /// on [failures] (`PlaybackFailureCause.notOpenable`, index in [items]).
  /// When the start item is one of them, the queue stops at the next
  /// playable item (after the last, the first), at zero. When none is
  /// playable, the queue is empty and an error state is published.
  ///
  /// Throws (and keeps the current queue) an [ArgumentError] when an item
  /// has no playable URI (see [OffbeatMediaItems.sourceOf]) and a
  /// [RangeError] when [startIndex] is outside [items] (an empty queue takes
  /// 0 only).
  Future<void> setQueue(
    List<MediaItem> items, {
    int startIndex = 0,
    Duration startPosition = Duration.zero,
  }) async {
    final sources = [
      for (final item in items) OffbeatMediaItems.sourceOf(item),
    ];
    if (items.isEmpty) {
      RangeError.checkValueInInterval(startIndex, 0, 0, 'startIndex');
    } else {
      RangeError.checkValidIndex(startIndex, items, 'startIndex');
    }
    final openable = await _openable(sources);
    final kept = [
      for (var i = 0; i < items.length; i++)
        if (openable[i]) i,
    ];
    final start = kept.contains(startIndex)
        ? startIndex
        : kept.firstWhere(
            (i) => i > startIndex,
            orElse: () => kept.firstOrNull ?? -1,
          );

    queue.add(List.unmodifiable([for (final i in kept) items[i]]));
    _clearFailures();
    await _engine.setSources(
      [for (final i in kept) sources[i]],
      index: kept.isEmpty ? 0 : kept.indexOf(start),
      position: start != startIndex || startPosition < Duration.zero
          ? Duration.zero
          : startPosition,
    );
    _publish(_engine.snapshot);

    for (var i = 0; i < items.length; i++) {
      if (openable[i] || _failures.isClosed) continue;
      _failures.add(
        PlaybackFailure(
          index: i,
          item: items[i],
          cause: PlaybackFailureCause.notOpenable,
          skipped: kept.isNotEmpty,
        ),
      );
    }
    if (items.isNotEmpty && kept.isEmpty) {
      _publishError(message: 'No item in the queue can be opened');
    }
  }

  /// One answer per source. When the check itself fails, every source counts
  /// as openable: playback is tried, and a source the engine cannot play is
  /// still reported and skipped while playing.
  Future<List<bool>> _openable(List<Uri> sources) async {
    try {
      return await _availability.canOpen(sources);
    } on Object {
      return List.filled(sources.length, true);
    }
  }

  /// Replaces the queue with [items] and stops at the first one, paused.
  @override
  Future<void> updateQueue(List<MediaItem> items) => setQueue(items);

  /// Plays from where the queue stands. After the end of the queue (repeat
  /// off), plays it again from the first item in play order. After the
  /// handler gave up on items that failed, tries them again.
  @override
  Future<void> play() async {
    _resumeAfterInterruption = false;
    if (queue.value.isEmpty) return;
    if (playbackState.value.processingState == AudioProcessingState.error) {
      _clearFailures();
    }
    if (_engine.snapshot.processing == EngineProcessing.completed) {
      final order = _engine.playOrder;
      if (order.isNotEmpty) {
        await _engine.seek(Duration.zero, index: order.first);
      }
    }
    await _engine.play();
  }

  @override
  Future<void> pause() async {
    _resumeAfterInterruption = false;
    await _engine.pause();
  }

  @override
  Future<void> stop() async {
    _resumeAfterInterruption = false;
    await _engine.stop();
  }

  /// Moves within the current item; [position] is kept between zero and the
  /// item's length (when known).
  @override
  Future<void> seek(Duration position) async {
    if (_engine.snapshot.index == null) return;
    var target = position < Duration.zero ? Duration.zero : position;
    final length = _engine.snapshot.duration ?? mediaItem.value?.duration;
    if (length != null && target > length) target = length;
    await _engine.seek(target);
  }

  /// Goes to the start of the next item in play order. On the last one:
  /// the first with repeat all, else nothing.
  @override
  Future<void> skipToNext() async {
    final current = _engine.snapshot.index;
    if (current == null) return;
    final next = TransportRules.nextIn(
      _engine.playOrder,
      current,
      wrap: TransportRules.skipsWrap(_repeat),
    );
    if (next == null) return;
    await _engine.seek(Duration.zero, index: next);
  }

  /// Restarts the current item when more than 3 s have played, else goes to
  /// the start of the item before it in play order. On the first item: the
  /// last with repeat all, else restarts it.
  @override
  Future<void> skipToPrevious() async {
    final current = _engine.snapshot.index;
    if (current == null) return;
    if (TransportRules.previousRestarts(_engine.position)) {
      await _engine.seek(Duration.zero);
      return;
    }
    final previous = TransportRules.previousIn(
      _engine.playOrder,
      current,
      wrap: TransportRules.skipsWrap(_repeat),
    );
    await _engine.seek(Duration.zero, index: previous ?? current);
  }

  /// Goes to the start of the queue item at [index], keeping play or pause.
  ///
  /// Throws a [RangeError] when [index] is outside the queue.
  @override
  Future<void> skipToQueueItem(int index) async {
    RangeError.checkValidIndex(index, queue.value, 'index');
    await _engine.seek(Duration.zero, index: index);
  }

  /// Plays the queue from the start of the item at [index].
  ///
  /// Throws a [RangeError] when [index] is outside the queue.
  Future<void> playFromIndex(int index) async {
    await skipToQueueItem(index);
    _clearFailures();
    await _engine.play();
  }

  /// Off, all or one. [AudioServiceRepeatMode.group] counts as all (the app
  /// has no groups).
  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    _repeat = switch (repeatMode) {
      AudioServiceRepeatMode.none => EngineRepeat.off,
      AudioServiceRepeatMode.one => EngineRepeat.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group => EngineRepeat.all,
    };
    await _engine.setRepeat(_repeat);
    _publish(_engine.snapshot);
  }

  /// On or off; turning it on keeps the current item and shuffles the rest
  /// after it. [AudioServiceShuffleMode.group] counts as on.
  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    _shuffle = shuffleMode != AudioServiceShuffleMode.none;
    await _engine.setShuffle(_shuffle);
    _publish(_engine.snapshot);
  }

  /// The app was swiped away from the recent apps: music that is playing
  /// goes on (the notification stays); otherwise the service stops.
  @override
  Future<void> onTaskRemoved() async {
    if (!_engine.snapshot.playing) await stop();
  }

  /// Stops listening to the engine and releases it.
  Future<void> dispose() async {
    await _subscription.cancel();
    for (final subscription in _focusSubscriptions) {
      await subscription.cancel();
    }
    await _failures.close();
    await _engine.dispose();
  }

  void _publish(EngineSnapshot snapshot) {
    if (snapshot.processing == EngineProcessing.ready &&
        snapshot.index != _failedIndex) {
      _clearFailures();
    }
    final playing = snapshot.playing;
    final items = queue.value;
    final index = snapshot.index;
    final current = index != null && index >= 0 && index < items.length
        ? items[index]
        : null;
    playbackState.add(
      PlaybackState(
        processingState: AudioProcessingState.values.byName(
          snapshot.processing.name,
        ),
        playing: playing,
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {MediaAction.seek},
        updatePosition: snapshot.updatePosition,
        updateTime: snapshot.updateTime,
        bufferedPosition: snapshot.bufferedPosition,
        // just_audio keeps index 0 for an empty playlist.
        queueIndex: current == null ? null : index,
        repeatMode: switch (_repeat) {
          EngineRepeat.off => AudioServiceRepeatMode.none,
          EngineRepeat.all => AudioServiceRepeatMode.all,
          EngineRepeat.one => AudioServiceRepeatMode.one,
        },
        shuffleMode: _shuffle
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
    if (mediaItem.value != current) mediaItem.add(current);
  }

  void _onInterruption(AudioInterruption interruption) {
    final playing = _engine.snapshot.playing;
    if (interruption.begin) {
      switch (interruption.kind) {
        case InterruptionKind.duck:
          unawaited(_engine.setVolume(duckedVolume));
        case InterruptionKind.pause:
          if (playing) {
            _resumeAfterInterruption = true;
            unawaited(_engine.pause());
          }
        case InterruptionKind.unknown:
          _resumeAfterInterruption = false;
          if (playing) unawaited(_engine.pause());
      }
      return;
    }
    switch (interruption.kind) {
      case InterruptionKind.duck:
        unawaited(_engine.setVolume(1));
      case InterruptionKind.pause:
        final resume = _resumeAfterInterruption && _preferences.resumeAfterCall;
        _resumeAfterInterruption = false;
        if (resume && queue.value.isNotEmpty) unawaited(_engine.play());
      case InterruptionKind.unknown:
        _resumeAfterInterruption = false;
    }
  }

  void _onBecomingNoisy() {
    if (!_preferences.pauseOnHeadphonesDisconnect) return;
    _resumeAfterInterruption = false;
    if (_engine.snapshot.playing) unawaited(_engine.pause());
  }

  void _clearFailures() {
    _failedInARow = 0;
    _failedIndex = null;
  }

  void _onEngineError(Object error, StackTrace stackTrace) {
    final engineError = error is PlaybackEngineException ? error : null;
    final index = engineError?.index ?? _engine.snapshot.index;
    final items = queue.value;
    if (index == null || index < 0 || index >= items.length) {
      _publishError(
        code: engineError?.code,
        message: engineError?.message ?? error.toString(),
      );
      return;
    }
    if (index == _failedIndex) return;
    _failedIndex = index;
    _failedInARow++;
    // Not from inside the engine's event: the engine may still be sending it
    // (just_audio defers its own skip on errors the same way).
    unawaited(
      Future.microtask(
        () => _skipPast(index, items[index], engineError, error),
      ),
    );
  }

  Future<void> _skipPast(
    int index,
    MediaItem item,
    PlaybackEngineException? engineError,
    Object error,
  ) async {
    final next = _failedInARow >= queue.value.length
        ? null
        : TransportRules.nextIn(
            _engine.playOrder,
            index,
            wrap: _repeat == EngineRepeat.all,
          );
    if (_failures.isClosed) return;
    _failures.add(
      PlaybackFailure(
        index: index,
        item: item,
        cause: PlaybackFailureCause.playbackError,
        skipped: next != null,
        code: engineError?.code,
        message: engineError?.message ?? error.toString(),
      ),
    );
    if (next != null) {
      await _engine.seek(Duration.zero, index: next);
      return;
    }
    await _engine.pause();
    _publishError(
      code: engineError?.code,
      message: engineError?.message ?? error.toString(),
    );
  }

  /// Shows the error in [playbackState] until the next engine state.
  void _publishError({int? code, required String message}) {
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
        playing: false,
        errorCode: code,
        errorMessage: message,
      ),
    );
  }
}
