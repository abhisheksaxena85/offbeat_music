import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../history/domain/play_source.dart';
import '../domain/playback_progress.dart';
import '../domain/playback_status.dart';
import '../domain/repeat_mode.dart';
import 'audio_providers.dart';
import 'offbeat_audio_handler.dart';
import 'play_queue.dart';

part 'playback_providers.g.dart';

// What screens read about playback (WI-025, ADR-002): screens watch these
// providers and call [PlayerControls]; they never touch the handler.
//
// - currentTrackProvider: the current queue item, or null.
// - playbackStatusProvider: playing, phase, error (changes rarely).
// - playbackPositionProvider: position, length and buffered, moving every
//   PlaybackProgress.uiTick while playing (only while something listens).
// - playQueueProvider, upNextProvider: the queue, its play order, what
//   plays next.
// - queueSourceProvider: where the queue was started from (WI-055).
// - shuffleEnabledProvider, repeatModeProvider.
// - playerControlsProvider: play, pause, seek, skips, shuffle, repeat.
//
// Every value is synchronous (no loading state): the handler always has a
// current state. Each provider notifies only when its value changes.

/// The handler's [PlaybackState] as it is published (every engine change).
/// Screens use the providers derived from it instead.
@Riverpod(keepAlive: true)
class HandlerPlaybackState extends _$HandlerPlaybackState {
  @override
  PlaybackState build() {
    final handler = ref.watch(audioHandlerProvider);
    final subscription = handler.playbackState.listen((s) => state = s);
    ref.onDispose(subscription.cancel);
    return handler.playbackState.value;
  }
}

/// The handler's queue (playable items only, queue order).
@Riverpod(keepAlive: true)
class HandlerQueue extends _$HandlerQueue {
  @override
  List<MediaItem> build() {
    final handler = ref.watch(audioHandlerProvider);
    final subscription = handler.queue.listen((items) => state = items);
    ref.onDispose(subscription.cancel);
    return handler.queue.value;
  }
}

/// The current queue item, or null when nothing is loaded. Moving between
/// two entries of the same track does not notify (the handler sends no new
/// item: `MediaItem ==` compares ids); the same song sent again with new
/// tags does (WI-046).
@Riverpod(keepAlive: true)
class CurrentTrack extends _$CurrentTrack {
  @override
  MediaItem? build() {
    final handler = ref.watch(audioHandlerProvider);
    final subscription = handler.mediaItem.listen((item) => state = item);
    ref.onDispose(subscription.cancel);
    return handler.mediaItem.value;
  }

  /// Every new item counts, also one with the same id: `MediaItem ==`
  /// compares ids only, and a tag edit (WI-046) sends the playing song
  /// again with new tags.
  @override
  bool updateShouldNotify(MediaItem? previous, MediaItem? next) =>
      !identical(previous, next);
}

/// Playing or paused, and where the player is ([PlaybackStatus]).
@Riverpod(keepAlive: true)
PlaybackStatus playbackStatus(Ref ref) {
  final state = ref.watch(handlerPlaybackStateProvider);
  final phase = switch (state.processingState) {
    AudioProcessingState.idle => PlayerPhase.idle,
    AudioProcessingState.loading => PlayerPhase.loading,
    AudioProcessingState.buffering => PlayerPhase.buffering,
    AudioProcessingState.ready => PlayerPhase.ready,
    AudioProcessingState.completed => PlayerPhase.completed,
    AudioProcessingState.error => PlayerPhase.error,
  };
  return PlaybackStatus(
    playing: state.playing,
    phase: phase,
    errorMessage: phase == PlayerPhase.error ? state.errorMessage : null,
  );
}

/// Whether shuffle is on.
@Riverpod(keepAlive: true)
bool shuffleEnabled(Ref ref) => ref.watch(
  handlerPlaybackStateProvider.select(
    (s) => s.shuffleMode != AudioServiceShuffleMode.none,
  ),
);

/// Repeat off, all or one.
@Riverpod(keepAlive: true)
RepeatMode repeatMode(Ref ref) => ref.watch(
  handlerPlaybackStateProvider.select((s) => repeatModeOf(s.repeatMode)),
);

/// The app's [RepeatMode] for audio_service's (group counts as all, as in
/// the handler).
RepeatMode repeatModeOf(AudioServiceRepeatMode mode) => switch (mode) {
  AudioServiceRepeatMode.none => RepeatMode.off,
  AudioServiceRepeatMode.one => RepeatMode.one,
  AudioServiceRepeatMode.all || AudioServiceRepeatMode.group => RepeatMode.all,
};

/// The queue, the current item and the play order ([PlayQueue]).
///
/// Read again on every handler state (not only when the index or a mode
/// changes): the play order is the handler's, which it publishes with the
/// state that follows a new queue.
@Riverpod(keepAlive: true)
PlayQueue playQueue(Ref ref) {
  final handler = ref.watch(audioHandlerProvider);
  final items = ref.watch(handlerQueueProvider);
  final state = ref.watch(handlerPlaybackStateProvider);
  return PlayQueue(
    items: items,
    currentIndex: state.queueIndex,
    playOrder: handler.playOrder,
    shuffle: state.shuffleMode != AudioServiceShuffleMode.none,
    repeat: repeatModeOf(state.repeatMode),
  );
}

/// What plays after the current item, in play order (with repeat all, the
/// items before it follow): Simple's "Up next" line and the Up Next list.
@Riverpod(keepAlive: true)
List<QueueEntry> upNext(Ref ref) => ref.watch(playQueueProvider).upNext;

/// Where the queue was started from (`OffbeatAudioHandler.queueSource`,
/// WI-055): Now Playing's "Playing from" (WI-037). The handler sets it
/// before it publishes a new queue, so it is read again on each queue.
@Riverpod(keepAlive: true)
PlaySource queueSource(Ref ref) {
  ref.watch(handlerQueueProvider);
  return ref.watch(audioHandlerProvider).queueSource;
}

/// The clock and the periodic timer [PlaybackPosition] ticks with; tests
/// override [playbackClockProvider] to move time themselves.
final class PlaybackClock {
  const PlaybackClock({
    this.now = DateTime.now,
    this.periodic = Timer.periodic,
  });

  final DateTime Function() now;
  final Timer Function(Duration period, void Function(Timer timer) tick)
  periodic;
}

@Riverpod(keepAlive: true)
PlaybackClock playbackClock(Ref ref) => const PlaybackClock();

/// How far the current item has played ([PlaybackProgress]), for the seek
/// bar and time labels.
///
/// Throttled for the UI: while playing it moves every
/// [PlaybackProgress.uiTick] (estimated from the handler's last state and
/// the clock, as audio_service does); while paused, loading or buffering
/// it does not tick. A new handler state (a seek, a skip, a pause, a queue
/// rebuilt after a stall) shows at once. Kept only while something listens,
/// so no timer runs without a seek bar on screen.
@riverpod
class PlaybackPosition extends _$PlaybackPosition {
  @override
  PlaybackProgress build() {
    final clock = ref.watch(playbackClockProvider);
    final state = ref.watch(handlerPlaybackStateProvider);
    final duration = ref.watch(currentTrackProvider.select((i) => i?.duration));
    final advancing =
        state.playing && state.processingState == AudioProcessingState.ready;

    PlaybackProgress at(DateTime now) => PlaybackProgress(
      position: PlaybackProgress.estimate(
        updatePosition: state.updatePosition,
        updateTime: state.updateTime,
        now: now,
        advancing: advancing,
        speed: state.speed,
        duration: duration,
      ),
      duration: duration,
      buffered: state.bufferedPosition,
    );

    if (advancing) {
      final timer = clock.periodic(
        PlaybackProgress.uiTick,
        (_) => this.state = at(clock.now()),
      );
      ref.onDispose(timer.cancel);
    }
    return at(clock.now());
  }
}

/// The commands screens give the player (play, pause, seek, skips, modes).
/// Each completes once the handler has done it; a seek always completes
/// (WI-025), also when the file it went into was deleted.
final class PlayerControls {
  const PlayerControls(this._handler);

  final OffbeatAudioHandler _handler;

  Future<void> play() => _handler.play();

  Future<void> pause() => _handler.pause();

  /// Pauses when playing, else plays.
  Future<void> playPause() =>
      _handler.playbackState.value.playing ? pause() : play();

  /// Moves within the current item (kept between zero and its length).
  Future<void> seek(Duration position) => _handler.seek(position);

  Future<void> skipToNext() => _handler.skipToNext();

  /// Restarts the item after 3 s, else goes to the one before.
  Future<void> skipToPrevious() => _handler.skipToPrevious();

  /// Goes to the start of the item at [index] (queue order, e.g.
  /// [QueueEntry.index]), keeping play or pause.
  Future<void> skipToQueueItem(int index) => _handler.skipToQueueItem(index);

  Future<void> setShuffle(bool enabled) => _handler.setShuffleMode(
    enabled ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
  );

  Future<void> toggleShuffle() => setShuffle(
    _handler.playbackState.value.shuffleMode == AudioServiceShuffleMode.none,
  );

  Future<void> setRepeat(RepeatMode mode) =>
      _handler.setRepeatMode(switch (mode) {
        RepeatMode.off => AudioServiceRepeatMode.none,
        RepeatMode.all => AudioServiceRepeatMode.all,
        RepeatMode.one => AudioServiceRepeatMode.one,
      });

  /// Off → all → one → off (the repeat button).
  Future<void> cycleRepeat() =>
      setRepeat(repeatModeOf(_handler.playbackState.value.repeatMode).next);
}

@Riverpod(keepAlive: true)
PlayerControls playerControls(Ref ref) =>
    PlayerControls(ref.watch(audioHandlerProvider));
