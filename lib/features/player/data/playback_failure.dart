import 'package:audio_service/audio_service.dart';

/// Why an item was not played.
enum PlaybackFailureCause {
  /// Its file could not be opened (gone, moved, no access) when the queue
  /// was set, or when playback stalled and the handler checked the queue
  /// again (a file deleted after the queue was set, BUG-002); it was left
  /// out of the queue.
  notOpenable,

  /// The engine failed on it while loading or playing.
  playbackError,

  /// While casting (WI-062): the Cast device cannot play its format (e.g.
  /// ALAC), or the phone could not serve the file; it was passed over.
  notCastable,
}

/// A queue item that could not be played, reported on
/// `OffbeatAudioHandler.failures` (WI-024, BUG-002), once per item.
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
  /// for [PlaybackFailureCause.notOpenable] (the item is not in the queue any
  /// more), in the list given to `setQueue` when found at that point, else
  /// in the queue as it was when playback stalled.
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
