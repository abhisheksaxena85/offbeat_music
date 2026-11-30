import 'artist.dart';
import 'media_id.dart';

/// Stores the library's artists (ADR-004).
abstract interface class ArtistRepository {
  /// Adds [artist], or replaces the stored artist with the same id.
  Future<void> save(Artist artist);

  /// The artist with [id], or null when there is none.
  Future<Artist?> byId(MediaId id);

  /// Every artist, in no particular order.
  Future<List<Artist>> all();

  /// Removes the artist with [id]. Returns false when there was none.
  Future<bool> delete(MediaId id);
}
