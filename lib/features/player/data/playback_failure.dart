import 'package:audio_service/audio_service.dart';

/// Why an item was not played.
enum PlaybackFailureCause {
  /// Its file could not be opened when the queue was set (gone, moved, no
  /// access); it was left out of the queue.
  notOpenable,

  /// The engine failed on it while loading or playing.
  playbackError,
}

/// A queue item that could not be played, reported on
/// `OffbeatAudioHandler.failures` (WI-024).
final class PlaybackFailure {
  const PlaybackFailure({
    required this.index,
    required this.item,
    required this.cause,
    required this.skipped,
    this.code,
    this.message,
  });

  /// Index of [item]: in the queue for [PlaybackFailureCause.playbackError];
  /// in the list given to `setQueue` for [PlaybackFailureCause.notOpenable]
  /// (the item is not in the queue).
  final int index;
  final MediaItem item;
  final PlaybackFailureCause cause;

  /// True when playback goes on with other items; false when nothing
  /// playable is left and the handler published an error state.
  final bool skipped;

  /// The engine's error code and message, for the log; not for display.
  final int? code;
  final String? message;

  @override
  String toString() =>
      'PlaybackFailure(${cause.name}, index: $index, ${item.id}, '
      'skipped: $skipped, '
      'code: $code, $message)';
}
