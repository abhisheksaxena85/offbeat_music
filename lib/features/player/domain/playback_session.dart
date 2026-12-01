import 'package:flutter/foundation.dart' show listEquals;

import '../../history/domain/play_source.dart';
import '../../library/domain/media_id.dart';
import 'repeat_mode.dart';

/// What was playing when the app was last used, restored at launch, paused
/// (WI-025). Pure Dart apart from `listEquals`.
final class PlaybackSession {
  PlaybackSession({
    required List<MediaId> trackIds,
    List<int>? playOrder,
    this.currentIndex,
    this.position = Duration.zero,
    this.shuffle = false,
    this.repeat = RepeatMode.off,
    this.source = PlaySource.other,
    required this.savedAt,
  }) : trackIds = List.unmodifiable(trackIds),
       playOrder = playOrder == null ? null : List.unmodifiable(playOrder);

  /// The queue, in queue order.
  final List<MediaId> trackIds;

  /// Indices of [trackIds] in the order they play (the shuffled order when
  /// [shuffle] is on); null for queue order.
  final List<int>? playOrder;

  /// Index in [trackIds] of the current item, or null when none was loaded.
  final int? currentIndex;

  /// How far the current item had played.
  final Duration position;
  final bool shuffle;
  final RepeatMode repeat;

  /// Where the queue was started from (WI-055); restored with it.
  final PlaySource source;

  /// When the session was last written (UTC).
  final DateTime savedAt;

  PlaybackSession copyWith({
    int? currentIndex,
    Duration? position,
    DateTime? savedAt,
  }) => PlaybackSession(
    trackIds: trackIds,
    playOrder: playOrder,
    currentIndex: currentIndex ?? this.currentIndex,
    position: position ?? this.position,
    shuffle: shuffle,
    repeat: repeat,
    source: source,
    savedAt: savedAt ?? this.savedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaybackSession &&
      listEquals(other.trackIds, trackIds) &&
      listEquals(other.playOrder, playOrder) &&
      other.currentIndex == currentIndex &&
      other.position == position &&
      other.shuffle == shuffle &&
      other.repeat == repeat &&
      other.source == source &&
      other.savedAt == savedAt;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(trackIds),
    playOrder == null ? null : Object.hashAll(playOrder!),
    currentIndex,
    position,
    shuffle,
    repeat,
    source,
    savedAt,
  );

  @override
  String toString() =>
      'PlaybackSession(${trackIds.length} tracks, current: $currentIndex at '
      '$position, shuffle: $shuffle, repeat: ${repeat.name}, $source)';
}

/// Keeps the one [PlaybackSession] (ADR-004: drift, `playback_sessions`).
abstract interface class PlaybackSessionRepository {
  /// The stored session, or null when there is none.
  Future<PlaybackSession?> load();

  /// Replaces the stored session with [session].
  Future<void> save(PlaybackSession session);

  /// Updates only the current item and position of the stored session (a
  /// cheap write while playing); does nothing when there is none.
  Future<void> savePlace({
    required int? currentIndex,
    required Duration position,
    required DateTime savedAt,
  });

  /// Forgets the stored session.
  Future<void> clear();
}
