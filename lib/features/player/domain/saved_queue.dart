import '../../library/domain/media_id.dart';

/// A queue saved by name (Studio Up Next, "Save queue", WI-025).
final class SavedQueue {
  const SavedQueue({
    required this.id,
    required this.name,
    required this.trackCount,
    required this.createdAt,
  });

  final int id;
  final String name;
  final int trackCount;

  /// When it was saved (UTC).
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is SavedQueue &&
      other.id == id &&
      other.name == name &&
      other.trackCount == trackCount &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, trackCount, createdAt);

  @override
  String toString() => 'SavedQueue($id, $name, $trackCount tracks)';
}

/// Stores saved queues (ADR-004: drift, `saved_queues` and
/// `saved_queue_entries`). A saved queue is written whole and never edited
/// in place; only its name changes.
abstract interface class SavedQueueRepository {
  /// Every saved queue, newest first; updates on every change.
  Stream<List<SavedQueue>> watchAll();

  /// The tracks of the saved queue [id], in the order they were saved; empty
  /// when there is no such queue.
  Future<List<MediaId>> trackIds(int id);

  /// Saves [trackIds] under [name] (trimmed). Throws an [ArgumentError] when
  /// the name is blank or there are no tracks.
  Future<SavedQueue> save(String name, List<MediaId> trackIds);

  /// Renames the saved queue [id]. Throws an [ArgumentError] when the name
  /// is blank or there is no such queue.
  Future<void> rename(int id, String name);

  /// Deletes the saved queue [id]. Returns false when there was none.
  Future<bool> delete(int id);
}
