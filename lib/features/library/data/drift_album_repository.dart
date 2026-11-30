import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/album.dart';
import '../domain/album_repository.dart';
import '../domain/media_id.dart';

/// [AlbumRepository] on the `albums` table.
class DriftAlbumRepository implements AlbumRepository {
  DriftAlbumRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(Album album) => _db
      .into(_db.albums)
      .insertOnConflictUpdate(
        AlbumsCompanion.insert(
          id: album.id.value,
          title: album.title,
          artist: album.artist,
          artistId: album.artistId.value,
          year: Value(album.year),
          trackCount: album.trackCount,
        ),
      );

  @override
  Future<Album?> byId(MediaId id) async {
    final row = await (_db.select(
      _db.albums,
    )..where((a) => a.id.equals(id.value))).getSingleOrNull();
    return row == null ? null : albumFromRow(row);
  }

  @override
  Future<List<Album>> all() async {
    final rows = await _db.select(_db.albums).get();
    return [for (final row in rows) albumFromRow(row)];
  }

  @override
  Future<bool> delete(MediaId id) async {
    final removed = await (_db.delete(
      _db.albums,
    )..where((a) => a.id.equals(id.value))).go();
    return removed > 0;
  }
}

/// The album in [row] (shared with the library queries).
Album albumFromRow(AlbumRow row) => Album(
  id: MediaId.parse(row.id),
  title: row.title,
  artist: row.artist,
  artistId: MediaId.parse(row.artistId),
  year: row.year,
  trackCount: row.trackCount,
);
