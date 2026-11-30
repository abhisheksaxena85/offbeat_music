import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../domain/playback_engine.dart';
import 'start_first_shuffle_order.dart';

/// The app's [PlaybackEngine]: one just_audio [AudioPlayer] (ADR-006).
///
/// A thin adapter; the rules (what skip previous does, where a seek may go,
/// skipping a file that cannot be played) live in `OffbeatAudioHandler`, its
/// only caller. just_audio's own skipping on errors stays off
/// (`maxSkipsOnError` 0, its default), and so does its own reaction to
/// interruptions (`handleInterruptions: false`): the handler applies the
/// user's settings for calls and headphones (`AudioFocus`). Gapless: the queue is one just_audio
/// playlist, which ExoPlayer plays without a gap between items.
final class JustAudioEngine implements PlaybackEngine {
  JustAudioEngine({AudioPlayer? player})
    : _player = player ?? AudioPlayer(handleInterruptions: false) {
    _subscriptions = [
      _player.playerEventStream.listen(
        (event) => _snapshots.add(snapshotOf(event)),
        onError: _forwardError,
      ),
      _player.errorStream.listen(_forwardError),
    ];
  }

  final AudioPlayer _player;
  final _snapshots = StreamController<EngineSnapshot>.broadcast();
  late final List<StreamSubscription<Object?>> _subscriptions;

  @override
  EngineSnapshot get snapshot => snapshotOf(_player.playerEvent);

  @override
  Stream<EngineSnapshot> get snapshots => _snapshots.stream;

  @override
  Duration get position => _player.position;

  @override
  List<int> get playOrder => _player.effectiveIndices;

  @override
  Future<void> setSources(
    List<Uri> sources, {
    int index = 0,
    Duration position = Duration.zero,
    List<int>? playOrder,
  }) async {
    await _player.pause();
    try {
      await _player.setAudioSources(
        [for (final uri in sources) AudioSource.uri(uri)],
        initialIndex: sources.isEmpty ? null : index,
        initialPosition: position,
        shuffleOrder: StartFirstShuffleOrder(index, order: playOrder),
      );
    } on PlayerInterruptedException {
      // A later setSources replaced this one; nothing to report.
    } on PlayerException catch (e) {
      // The first item could not be loaded. Reported like a failure while
      // playing (the handler ignores a second report of the same item).
      _forwardError(e);
    }
  }

  @override
  Future<void> play() async {
    // just_audio's play() completes only when playback pauses or stops, so it
    // is not awaited. A failure to play is reported on errorStream, which
    // reaches [snapshots] as a PlaybackEngineException.
    unawaited(_player.play().catchError((Object _) {}));
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position, {int? index}) =>
      _player.seek(position, index: index);

  @override
  Future<void> setRepeat(EngineRepeat mode) =>
      _player.setLoopMode(LoopMode.values.byName(mode.name));

  @override
  Future<void> setShuffle(bool enabled) async {
    // A fresh order that starts with the current item.
    if (enabled) await _player.shuffle();
    await _player.setShuffleModeEnabled(enabled);
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _snapshots.close();
    await _player.dispose();
  }

  void _forwardError(Object error, [StackTrace? stackTrace]) {
    // A load replaced or stopped by a later command (just_audio aborts it):
    // not a source that failed (BUG-002: the handler stops a stuck engine
    // before rebuilding its playlist).
    if (_snapshots.isClosed || isAbort(error)) return;
    _snapshots.addError(
      error is PlayerException ? engineExceptionOf(error) : error,
      stackTrace,
    );
  }

  /// just_audio's code for a load it aborted (`ERROR_ABORT` on Android).
  static const abortCode = 10000000;

  /// Whether [error] only says that just_audio aborted a load because a
  /// later command replaced or stopped it.
  static bool isAbort(Object error) =>
      error is PlayerInterruptedException ||
      (error is PlayerException && error.code == abortCode);

  /// The engine state for one just_audio [PlayerEvent].
  static EngineSnapshot snapshotOf(PlayerEvent event) {
    final playback = event.playbackEvent;
    return EngineSnapshot(
      playing: event.playing,
      processing: EngineProcessing.values.byName(playback.processingState.name),
      index: playback.currentIndex,
      updatePosition: playback.updatePosition,
      updateTime: playback.updateTime,
      bufferedPosition: playback.bufferedPosition,
      duration: playback.duration,
    );
  }

  /// The engine error for one just_audio [PlayerException].
  static PlaybackEngineException engineExceptionOf(PlayerException e) =>
      PlaybackEngineException(index: e.index, code: e.code, message: e.message);
}
