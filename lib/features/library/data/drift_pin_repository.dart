import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../domain/pin.dart';
import '../domain/pin_repository.dart';
import 'drift_album_repository.dart';
import 'drift_artist_repository.dart';
import 'drift_library_listings.dart';

/// [PinRepository] on the `pins` table (schema v3).
class DriftPinRepository implements PinRepository {
  DriftPinRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<PinnedItem>> pinned() {
    final query = _db.select(_db.pins)
      ..orderBy([
        (p) => OrderingTerm.asc(p.pinnedAt),
        (p) => OrderingTerm.asc(p.kind),
        (p) => OrderingTerm.asc(p.targetId),
      ]);
    // Watched over the pins and every table a target is read from, so a
    // renamed playlist or a new like updates the row; targets are read for
    // each emission. A pin whose target is missing is skipped, not deleted.
    return _db
        .customSelect(
          'SELECT kind, target_id FROM pins',
          readsFrom: {
            _db.pins,
            _db.albums,
            _db.artists,
            _db.playlists,
            _db.playlistEntries,
            _db.likes,
            _db.tracks,
          },
        )
        .watch()
        .asyncMap((_) async {
          final items = <PinnedItem>[];
          for (final row in await query.get()) {
            final target = PinTarget.tryParse(row.kind, row.targetId);
            final item = target == null ? null : await _resolve(target);
            if (item != null) items.add(item);
          }
          return items;
        });
  }

  @override
  Stream<bool> isPinned(PinTarget target) =>
      (_db.selectOnly(_db.pins)
            ..addColumns([_db.pins.kind])
            ..where(_matches(target)))
          .watch()
          .map((rows) => rows.isNotEmpty);

  @override
  Future<void> pin(PinTarget target, {required DateTime at}) => _db
      .into(_db.pins)
      .insert(
        PinsCompanion.insert(
          kind: target.kind.name,
          targetId: target.key,
          pinnedAt: storedDateTime(at),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  @override
  Future<bool> unpin(PinTarget target) async {
    final removed = await (_db.delete(
      _db.pins,
    )..where((_) => _matches(target))).go();
    return removed > 0;
  }

  Expression<bool> _matches(PinTarget target) =>
      _db.pins.kind.equals(target.kind.name) &
      _db.pins.targetId.equals(target.key);

  Future<PinnedItem?> _resolve(PinTarget target) async {
    switch (target) {
      case LikedSongsPin():
        final count = await _db
            .customSelect(
              'SELECT COUNT(*) AS n FROM likes l '
              'WHERE l.track_id IN (SELECT id FROM tracks)',
            )
            .getSingle();
        return PinnedLikedSongs(trackCount: count.read<int>('n'));
      case AlbumPin(:final albumId):
        final row = await (_db.select(
          _db.albums,
        )..where((a) => a.id.equals(albumId.value))).getSingleOrNull();
        return row == null ? null : PinnedAlbum(albumFromRow(row));
      case ArtistPin(:final artistId):
        final row = await (_db.select(
          _db.artists,
        )..where((a) => a.id.equals(artistId.value))).getSingleOrNull();
        return row == null ? null : PinnedArtist(artistFromRow(row));
      case PlaylistPin(:final playlistId):
        final row = await _db
            .customSelect(
              'SELECT p.*, (SELECT COUNT(*) FROM playlist_entries e '
              'WHERE e.playlist_id = p.id) AS entry_count '
              'FROM playlists p WHERE p.id = ?1',
              variables: [Variable.withInt(playlistId)],
            )
            .getSingleOrNull();
        return row == null
            ? null
            : PinnedPlaylist(
                playlistSummaryFromRow(
                  _db.playlists.map(row.data),
                  row.read<int>('entry_count'),
                ),
              );
    }
  }
}
