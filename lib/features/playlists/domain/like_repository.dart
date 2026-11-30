import '../../library/domain/media_id.dart';
import 'like.dart';

/// Stores liked tracks, which make the "Liked songs" list (S-21; ADR-004).
///
/// Timestamps come back in UTC with whole milliseconds.
abstract interface class LikeRepository {
  /// Adds [like], or replaces the like of its track (with its new time).
  Future<void> save(Like like);

  /// The like of the track with [trackId], or null when it is not liked.
  Future<Like?> forTrack(MediaId trackId);

  /// Every like, newest first.
  Future<List<Like>> all();

  /// Every like, newest first; updates on every change (the "Liked songs"
  /// list, WI-025).
  Stream<List<Like>> watchAll();

  /// Whether the track with [trackId] is liked; updates on every change
  /// (the heart, WI-025).
  Stream<bool> watchIsLiked(MediaId trackId);

  /// Removes the like of the track with [trackId]. Returns false when it
  /// was not liked.
  Future<bool> delete(MediaId trackId);
}
