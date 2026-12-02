/// The player the audio handler drives (ADR-006, WI-024).
///
/// `OffbeatAudioHandler` is the only caller (ADR-006: only the handler talks
/// to the player). The app's implementation is `JustAudioEngine`, around one
/// just_audio `AudioPlayer`; tests use a fake. Pure Dart: no Flutter or
/// plugin types cross this interface.
abstract interface class PlaybackEngine {
  /// The latest state; [snapshots] repeats it on every change.
  EngineSnapshot get snapshot;

  /// Every state change. A source that cannot be played is reported as a
  /// [PlaybackEngineException] error event; the stream stays open.
  Stream<EngineSnapshot> get snapshots;

  /// The position in the current item now (it moves while playing, unlike
  /// [EngineSnapshot.updatePosition]).
  Duration get position;

  /// The index of the item the engine has just moved to by itself, because
  /// the one before it ended (not a seek, skip or new playlist; WI-042: the
  /// handler's pause between songs with gapless off). Repeat one restarting
  /// an item is reported with that item's index.
  Stream<int> get autoAdvances;

  /// Indices of the loaded sources in the order they play.
  List<int> get playOrder;

  /// Replaces every loaded source and stops at [index] / [position], paused.
  /// With shuffle on, the new play order starts at [index], unless
  /// [playOrder] gives it (every source index once, e.g. the order kept when
  /// a playlist is rebuilt without some items, BUG-002); a [playOrder] that
  /// is not such a list is ignored.
  ///
  /// When the source at [index] cannot be loaded, the failure is reported on
  /// [snapshots] (never thrown), as it is while playing.
  Future<void> setSources(
    List<Uri> sources, {
    int index = 0,
    Duration position = Duration.zero,
    List<int>? playOrder,
  });

  /// Inserts [sources] before the source at [index] (at the end when
  /// [index] is the number of sources), without interrupting playback: the
  /// current item stays current (its index moves on when the insert is
  /// before it). WI-025.
  ///
  /// [playOrder] is the whole play order after the insert (every source
  /// index once); the engine follows it while shuffle is on. Without it (or
  /// when it is not such a list), the engine places the new sources itself.
  Future<void> insertSources(
    int index,
    List<Uri> sources, {
    List<int>? playOrder,
  });

  /// Removes the sources from [start] up to, not including, [end], without
  /// interrupting playback. The range must not hold the current item.
  /// [playOrder] as in [insertSources]. WI-025.
  Future<void> removeSources(int start, int end, {List<int>? playOrder});

  /// Moves the source at [from] so that it ends up at [to], without
  /// interrupting playback (the current item stays current). [playOrder] as
  /// in [insertSources]. WI-025.
  Future<void> moveSource(int from, int to, {List<int>? playOrder});

  /// Replaces the play order used while shuffle is on with [order] (every
  /// source index once; anything else is ignored), without interrupting
  /// playback. WI-025.
  Future<void> setPlayOrder(List<int> order);

  /// Starts or resumes playback. Completes once playback has been asked to
  /// start, not when it ends.
  Future<void> play();

  Future<void> pause();

  /// Moves to [position] in the item at [index] (the current item when
  /// null). Keeps playing or paused as it was.
  ///
  /// May never complete when the engine gets stuck on the item and is then
  /// stopped or given new sources (just_audio 0.10.6 on a file deleted after
  /// the queue was set, BUG-002); callers that must go on do not wait past
  /// that (`OffbeatAudioHandler`, WI-025).
  Future<void> seek(Duration position, {int? index});

  /// What plays after the end of an item: the next one ([EngineRepeat.off]),
  /// the next one and the first after the last ([EngineRepeat.all]), or the
  /// same item again ([EngineRepeat.one]).
  Future<void> setRepeat(EngineRepeat mode);

  /// Turns shuffle on or off. Turning it on makes a new [playOrder] that
  /// starts with the current item; turning it off goes back to queue order
  /// from the current item.
  Future<void> setShuffle(bool enabled);

  /// Output level from 0 (silent) to 1 (full), e.g. for ducking.
  Future<void> setVolume(double volume);

  /// Playback speed, 1.0 = normal; the pitch stays (WI-042).
  Future<void> setSpeed(double speed);

  /// Stops playback and releases the decoder; the sources stay loaded.
  Future<void> stop();

  Future<void> dispose();
}

/// What the engine plays after the end of an item.
enum EngineRepeat { off, all, one }

/// Where the engine is with the loaded sources (just_audio's processing
/// states).
enum EngineProcessing { idle, loading, buffering, ready, completed }

/// One state of a [PlaybackEngine].
final class EngineSnapshot {
  EngineSnapshot({
    this.playing = false,
    this.processing = EngineProcessing.idle,
    this.index,
    this.updatePosition = Duration.zero,
    DateTime? updateTime,
    this.bufferedPosition = Duration.zero,
    this.duration,
  }) : updateTime = updateTime ?? DateTime.now();

  /// Whether the engine plays, or will as soon as it is [EngineProcessing.ready].
  final bool playing;
  final EngineProcessing processing;

  /// Index of the current source, or null when nothing is loaded.
  final int? index;

  /// The position at [updateTime].
  final Duration updatePosition;
  final DateTime updateTime;
  final Duration bufferedPosition;

  /// Length of the current source, or null while unknown.
  final Duration? duration;

  @override
  bool operator ==(Object other) =>
      other is EngineSnapshot &&
      other.playing == playing &&
      other.processing == processing &&
      other.index == index &&
      other.updatePosition == updatePosition &&
      other.updateTime == updateTime &&
      other.bufferedPosition == bufferedPosition &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(
    playing,
    processing,
    index,
    updatePosition,
    updateTime,
    bufferedPosition,
    duration,
  );

  @override
  String toString() =>
      'EngineSnapshot(playing: $playing, $processing, index: $index, '
      'at: $updatePosition, duration: $duration)';
}

/// A source the engine could not play (e.g. a file that is gone).
final class PlaybackEngineException implements Exception {
  const PlaybackEngineException({this.index, this.code, this.message});

  /// Index of the source that failed, when the engine knows it.
  final int? index;
  final int? code;
  final String? message;

  @override
  String toString() =>
      'PlaybackEngineException(index: $index, code: $code, $message)';
}
