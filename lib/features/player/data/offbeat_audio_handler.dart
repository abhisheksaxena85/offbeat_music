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
/// - Stalls (BUG-002): just_audio reports nothing for a file deleted after
///   the queue was set; it stays loading or buffering once it prepares that
///   item, or reports it only after about 3 s per file. When playback has
///   made no progress for [stallLimit] (loading or buffering, also across
///   items, e.g. one slow engine error after another) while the current or
///   next item is a local file, the handler checks the queue again
///   ([SourceAvailability]). Items that are gone are left out:
///   the playlist is rebuilt at the same item and position (or, when the
///   current item is gone, at the start of the next playable one in play
///   order), keeping the shuffle order and repeat mode, each gone item is
///   reported once on [failures] (not again when the engine-error skip
///   already reported it), and playback goes on as it was (playing
///   or paused). When nothing playable follows, playback stops with an
///   error state. When every item is still there (a slow file), nothing is
///   skipped; the handler looks again after another [stallLimit].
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
    this.stallLimit = defaultStallLimit,
    Timer Function(Duration duration, void Function() callback)? timer,
  }) : _startTimer = timer ?? Timer.new {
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

  /// How long the engine may load or buffer a local file before the handler
  /// checks whether a queued file is gone (BUG-002), so that a stall on a
  /// deleted file lasts at most about 4 s: this, plus the check and the
  /// reload (0.1–0.5 s). Present files never got near it: on the API 37
  /// emulator, 10 files in five formats (3 and 10 minutes) loaded, sought
  /// and joined in at most 0.55 s idle and 1.9 s with the device fully
  /// busy (BUG-002 work item, §7). Too short a limit would only cost an
  /// extra check: a file that is still there is never skipped.
  static const defaultStallLimit = Duration(milliseconds: 3500);

  /// See [defaultStallLimit]; tests pass a fake timer instead of waiting.
  final Duration stallLimit;
  final Timer Function(Duration, void Function()) _startTimer;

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

  /// Runs out [stallLimit] after playback stopped making progress (see
  /// [_isStuck]); not started again while it stays stuck, even when the
  /// engine moves from one item to another (one slow engine error after
  /// another is still one stall).
  Timer? _stallTimer;
  bool _stallCheckRunning = false;

  /// The playlist is being rebuilt; engine errors about the one it replaces
  /// are ignored.
  bool _rebuilding = false;

  /// Queue indices the engine-error skip already reported for this queue;
  /// the stall check does not report them again.
  final _reportedByEngine = <int>{};

  /// Changes whenever the queue is replaced, so a stall check that was
  /// running meanwhile leaves the new queue alone.
  int _queueVersion = 0;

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
    _queueVersion++;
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

    _queueVersion++;
    _stopStallWatch();
    _reportedByEngine.clear();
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
    _stopStallWatch();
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
    _watchForStall(snapshot);
  }

  /// Whether playback is stuck in [snapshot]: the engine is loading or
  /// buffering a queue item (or idle while it should play, between an
  /// engine error and the skip past it), and that item or the next one is a
  /// local file.
  bool _isStuck(EngineSnapshot snapshot) {
    final waiting = switch (snapshot.processing) {
      EngineProcessing.loading || EngineProcessing.buffering => true,
      EngineProcessing.idle => snapshot.playing,
      EngineProcessing.ready || EngineProcessing.completed => false,
    };
    final index = snapshot.index;
    final items = queue.value;
    if (!waiting || index == null || index < 0 || index >= items.length) {
      return false;
    }
    bool local(int i) => switch (OffbeatMediaItems.sourceOf(items[i]).scheme) {
      'file' || 'content' => true,
      _ => false,
    };
    final next = TransportRules.nextIn(
      _engine.playOrder,
      index,
      wrap: _repeat == EngineRepeat.all,
    );
    return local(index) || (next != null && next < items.length && local(next));
  }

  /// Starts the stall timer when playback gets stuck and stops it when it
  /// makes progress again.
  void _watchForStall(EngineSnapshot snapshot) {
    if (!_isStuck(snapshot)) {
      _stopStallWatch();
    } else if (_stallTimer == null) {
      _startStallWatch();
    }
  }

  void _startStallWatch() {
    _stallTimer?.cancel();
    _stallTimer = _startTimer(stallLimit, () {
      if (_stallCheckRunning) {
        // A check is still running; look again after another limit.
        _startStallWatch();
      } else {
        unawaited(_checkStall());
      }
    });
  }

  void _stopStallWatch() {
    _stallTimer?.cancel();
    _stallTimer = null;
  }

  /// Playback has been stuck for [stallLimit]: checks the queue again and
  /// leaves out the items that are gone. A present file is never skipped.
  Future<void> _checkStall() async {
    _stallCheckRunning = true;
    try {
      final version = _queueVersion;
      final items = queue.value;
      final sources = [
        for (final item in items) OffbeatMediaItems.sourceOf(item),
      ];
      final List<bool> openable;
      try {
        openable = await _availability.canOpen(sources);
      } on Object {
        return; // Cannot tell: nothing is skipped, looked at again later.
      }
      if (_failures.isClosed ||
          version != _queueVersion ||
          !_isStuck(_engine.snapshot) ||
          openable.every((ok) => ok)) {
        return;
      }
      await _rebuildWithout(items, sources, openable);
    } finally {
      _stallCheckRunning = false;
      if (!_failures.isClosed) {
        // Still stuck (a slow file, or the rebuilt playlist is loading):
        // a new limit from now; otherwise the watch stops.
        _isStuck(_engine.snapshot) ? _startStallWatch() : _stopStallWatch();
      }
    }
  }

  /// Gives the engine [items] without the ones [openable] marks as gone, at
  /// the same logical place: the current item and position when it is
  /// still there, else the start of the next playable item in play order
  /// (wrapping with repeat all). The play order of the kept items stays the
  /// same. Reports each gone item once (not again when the engine-error
  /// skip already reported it); playback goes on as it was, or
  /// stops with an error state when nothing playable follows.
  Future<void> _rebuildWithout(
    List<MediaItem> items,
    List<Uri> sources,
    List<bool> openable,
  ) async {
    final snapshot = _engine.snapshot;
    final current = snapshot.index!;
    final order = _engine.playOrder;
    int? target;
    var position = Duration.zero;
    if (openable[current]) {
      target = current;
      position = _engine.position;
    } else {
      final wrap = _repeat == EngineRepeat.all;
      var at = current;
      while (true) {
        final next = TransportRules.nextIn(order, at, wrap: wrap);
        if (next == null || next == current) break;
        if (next < openable.length && openable[next]) {
          target = next;
          break;
        }
        at = next;
      }
    }

    final kept = [
      for (var i = 0; i < items.length; i++)
        if (openable[i]) i,
    ];
    final newIndex = {for (var k = 0; k < kept.length; k++) kept[k]: k};
    final newOrder = [for (final i in order) ?newIndex[i]];
    final goesOn = target != null;

    final alreadyReported = {..._reportedByEngine};
    _queueVersion++;
    _stopStallWatch();
    _reportedByEngine.clear();
    queue.add(List.unmodifiable([for (final i in kept) items[i]]));
    _clearFailures();
    _rebuilding = true;
    try {
      // Releases the stuck player first: just_audio would otherwise take
      // the new sources only once its retries on the gone file run out
      // (about 3 s on the API 37 emulator, BUG-002 §7).
      await _engine.stop();
      await _engine.setSources(
        [for (final i in kept) sources[i]],
        index: goesOn ? newIndex[target]! : newOrder.firstOrNull ?? 0,
        position: position,
        playOrder: _shuffle ? newOrder : null,
      );
    } finally {
      _rebuilding = false;
    }
    _publish(_engine.snapshot);

    for (var i = 0; i < items.length; i++) {
      if (openable[i] || alreadyReported.contains(i) || _failures.isClosed) {
        continue;
      }
      _failures.add(
        PlaybackFailure(
          index: i,
          item: items[i],
          cause: PlaybackFailureCause.notOpenable,
          skipped: goesOn,
          message: 'Gone after the queue was set (playback stalled)',
        ),
      );
    }
    if (!goesOn) {
      _publishError(
        message: kept.isEmpty
            ? 'No item in the queue can be opened'
            : 'Nothing after the current item can be opened',
      );
    } else if (snapshot.playing) {
      await _engine.play();
    }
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
    if (_rebuilding) return; // About the playlist being replaced.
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
    _reportedByEngine.add(index);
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
