import 'lyrics_cache_entry.dart';
import 'media_id.dart';

/// Keeps the lyrics read from each track's file (ADR-004), so the file is
/// read once and lyrics can be searched.
///
/// Timestamps come back in UTC with whole milliseconds.
abstract interface class LyricsCacheRepository {
  /// Adds [entry], or replaces the cached lyrics of its track.
  Future<void> save(LyricsCacheEntry entry);

  /// The cached lyrics of the track with [trackId], or null when its file
  /// has not been read yet.
  Future<LyricsCacheEntry?> forTrack(MediaId trackId);

  /// Forgets the lyrics of the track with [trackId]. Returns false when none
  /// were cached.
  Future<bool> delete(MediaId trackId);
}
