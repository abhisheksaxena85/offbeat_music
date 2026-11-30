import '../../../core/database/app_database.dart';
import '../domain/artist.dart';
import '../domain/artist_repository.dart';
import '../domain/media_id.dart';

/// [ArtistRepository] on the `artists` table.
class DriftArtistRepository implements ArtistRepository {
  DriftArtistRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(Artist artist) => _db
      .into(_db.artists)
      .insertOnConflictUpdate(
        ArtistsCompanion.insert(
          id: artist.id.value,
          name: artist.name,
          albumCount: artist.albumCount,
          trackCount: artist.trackCount,
        ),
      );

  @override
  Future<Artist?> byId(MediaId id) async {
    final row = await (_db.select(
      _db.artists,
    )..where((a) => a.id.equals(id.value))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<List<Artist>> all() async {
    final rows = await _db.select(_db.artists).get();
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<bool> delete(MediaId id) async {
    final removed = await (_db.delete(
      _db.artists,
    )..where((a) => a.id.equals(id.value))).go();
    return removed > 0;
  }
}

Artist _fromRow(ArtistRow row) => Artist(
  id: MediaId.parse(row.id),
  name: row.name,
  albumCount: row.albumCount,
  trackCount: row.trackCount,
);
