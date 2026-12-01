import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/playback_providers.dart';
import '../../data/queue_providers.dart';
import '../../domain/saved_queue.dart';
import 'now_playing_controller.dart';

part 'up_next_controller.g.dart';

// The shared Up Next controller (S-32; WI-037): Simple's and Studio's Up
// Next show the same queue and give the same commands through these
// providers; Studio's layout adds saved queues and Clear (ADR-001). The
// queue comes from the playback layer (WI-025); the sheet never touches the
// audio handler.

/// One row of the Up Next list: the queue entry's place in the queue (what
/// the commands take) and the track as the rows show it.
final class UpNextEntry {
  const UpNextEntry(this.index, this.track);

  /// Position in the queue (queue order, `QueueEntry.index`).
  final int index;
  final NowPlayingTrack track;

  @override
  bool operator ==(Object other) =>
      other is UpNextEntry && other.index == index && other.track == track;

  @override
  int get hashCode => Object.hash(index, track);

  @override
  String toString() => 'UpNextEntry($index, ${track.id})';
}

/// What plays after the current track, in play order (with repeat all, the
/// tracks before it follow): the "Next up" rows.
@riverpod
List<UpNextEntry> upNextEntries(Ref ref) => [
  for (final entry in ref.watch(upNextProvider))
    UpNextEntry(entry.index, NowPlayingTrack.of(entry.item)),
];

/// Studio's saved queues, newest first (empty while they load).
@riverpod
List<SavedQueue> upNextSavedQueues(Ref ref) =>
    ref.watch(savedQueuesProvider).value ?? const [];

/// The commands Up Next gives: play a row, move, remove, Clear, the two
/// modes, and Studio's saved queues. Each completes once it is done.
final class UpNextActions {
  const UpNextActions(this._ref);

  final Ref _ref;

  PlayerControls get _player => _ref.read(playerControlsProvider);

  /// Plays from the queue entry at [queueIndex] (keeping play or pause).
  Future<void> play(int queueIndex) => _player.skipToQueueItem(queueIndex);

  /// Moves the row at [from] to [to] (positions in the "Next up" list, as
  /// they are before the move).
  Future<void> move(int from, int to) =>
      _ref.read(queueControlsProvider).moveUpNext(from, to);

  /// Takes the queue entry at [queueIndex] out of the queue.
  Future<void> remove(int queueIndex) =>
      _ref.read(queueControlsProvider).remove(queueIndex);

  /// Takes everything after the current track out ("Clear").
  Future<void> clear() => _ref.read(queueControlsProvider).clearUpNext();

  Future<void> toggleShuffle() => _player.toggleShuffle();

  /// Off → all → one → off.
  Future<void> cycleRepeat() => _player.cycleRepeat();

  /// Saves the queue, in the order it plays, as [name] ("Save queue").
  Future<SavedQueue> saveQueue(String name) =>
      _ref.read(queueControlsProvider).saveQueue(name);

  /// Plays the saved queue [id] from its first track; false when none of
  /// its tracks is in the library any more (the queue stays as it was).
  Future<bool> playSavedQueue(int id) =>
      _ref.read(queueControlsProvider).playSavedQueue(id);

  Future<bool> deleteSavedQueue(int id) =>
      _ref.read(queueControlsProvider).deleteSavedQueue(id);
}

/// Kept alive: a command may finish after the sheet closed (a saved
/// queue's delete runs when its undo bar goes).
@Riverpod(keepAlive: true)
UpNextActions upNextActions(Ref ref) => UpNextActions(ref);
