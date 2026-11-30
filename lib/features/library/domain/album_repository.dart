import 'album.dart';
import 'media_id.dart';

/// Stores the library's albums (ADR-004).
abstract interface class AlbumRepository {
  /// Adds [album], or replaces the stored album with the same id.
  Future<void> save(Album album);

  /// The album with [id], or null when there is none.
  Future<Album?> byId(MediaId id);

  /// Every album, in no particular order.
  Future<List<Album>> all();

  /// Removes the album with [id]. Returns false when there was none.
  Future<bool> delete(MediaId id);
}
