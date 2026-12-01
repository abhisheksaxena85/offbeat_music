import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../../library/domain/media_id.dart';
import '../domain/playlist.dart';
import '../domain/playlist_entry.dart';
import '../domain/playlist_repository.dart';

/// [PlaylistRepository] on the `playlists` and `playlist_entries` tables.
///
/// Every change runs in one transaction. `UNIQUE(playlist_id, position)` is
/// checked row by row while an UPDATE runs, so entries that shift are first
/// parked at negative positions and then written to their final ones.
class DriftPlaylistRepository implements PlaylistRepository {
  /// [clock] gives the time for `createdAt`, `updatedAt` and `addedAt`.
  DriftPlaylistRepository(this._db, {this._clock = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Where the moving entry waits during [move]; shifted entries park at
  /// -2 and below.
  static const int _movingPosition = -1;

  DateTime _now() => storedDateTime(_clock());

  @override
  Future<Playlist> create({
    required String name,
    String? description,
    String? coverPath,
    bool isSmart = false,
  }) async {
    final now = _now();
    final id = await _db
        .into(_db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: name,
            description: Value(description),
            coverPath: Value(coverPath),
            isSmart: Value(isSmart),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return Playlist(
      id: id,
      name: name,
      description: description,
      coverPath: coverPath,
      isSmart: isSmart,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<Playlist?> byId(int id) async {
    final row = await (_db.select(
      _db.playlists,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    return row == null ? null : _playlistFromRow(row);
  }

  @override
  Future<List<Playlist>> all() async {
    final rows = await _db.select(_db.playlists).get();
    return [for (final row in rows) _playlistFromRow(row)];
  }

  @override
  Stream<Playlist?> watchById(int id) =>
      (_db.select(_db.playlists)..where((p) => p.id.equals(id)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : _playlistFromRow(row));

  @override
  Future<Playlist?> update(Playlist playlist) => _db.transaction(() async {
    final changed =
        await (_db.update(
          _db.playlists,
        )..where((p) => p.id.equals(playlist.id))).write(
          PlaylistsCompanion(
            name: Value(playlist.name),
            description: Value(playlist.description),
            coverPath: Value(playlist.coverPath),
            isSmart: Value(playlist.isSmart),
            updatedAt: Value(_now()),
          ),
        );
    return changed == 0 ? null : byId(playlist.id);
  });

  @override
  Future<bool> delete(int id) async {
    // Entries and the smart rule go with it (ON DELETE CASCADE).
    final removed = await (_db.delete(
      _db.playlists,
    )..where((p) => p.id.equals(id))).go();
    return removed > 0;
  }

  @override
  Future<void> restore(Playlist playlist, List<PlaylistEntry> entries) =>
      _db.transaction(() async {
        if (await byId(playlist.id) != null) {
          throw StateError('Playlist ${playlist.id} exists');
        }
        await _db
            .into(_db.playlists)
            .insert(
              PlaylistsCompanion.insert(
                id: Value(playlist.id),
                name: playlist.name,
                description: Value(playlist.description),
                coverPath: Value(playlist.coverPath),
                isSmart: Value(playlist.isSmart),
                createdAt: storedDateTime(playlist.createdAt),
                updatedAt: storedDateTime(playlist.updatedAt),
              ),
            );
        final ordered = [...entries]
          ..sort((a, b) => a.position.compareTo(b.position));
        for (final (position, entry) in ordered.indexed) {
          await _db
              .into(_db.playlistEntries)
              .insert(
                PlaylistEntriesCompanion.insert(
                  id: Value(entry.id),
                  playlistId: playlist.id,
                  trackId: entry.trackId.value,
                  position: position,
                  addedAt: storedDateTime(entry.addedAt),
                ),
              );
        }
      });

  @override
  Future<List<PlaylistEntry>> entries(int playlistId) async {
    final rows = await _entriesQuery(playlistId).get();
    return [for (final row in rows) _entryFromRow(row)];
  }

  @override
  Stream<List<PlaylistEntry>> watchEntries(int playlistId) =>
      _entriesQuery(playlistId)
          .watch()
          .map((rows) => [for (final row in rows) _entryFromRow(row)]);

  SimpleSelectStatement<$PlaylistEntriesTable, PlaylistEntryRow> _entriesQuery(
    int playlistId,
  ) => _db.select(_db.playlistEntries)
    ..where((e) => e.playlistId.equals(playlistId))
    ..orderBy([(e) => OrderingTerm.asc(e.position)]);

  @override
  Future<List<PlaylistEntry>> insert(
    int playlistId,
    List<MediaId> trackIds, {
    int? at,
  }) => _db.transaction(() async {
    if (await byId(playlistId) == null) {
      throw ArgumentError.value(playlistId, 'playlistId', 'No such playlist');
    }
    final count = await _entryCount(playlistId);
    final start = at ?? count;
    RangeError.checkValueInInterval(start, 0, count, 'at');
    if (trackIds.isEmpty) return const <PlaylistEntry>[];

    await _shift(playlistId, from: start, until: count, by: trackIds.length);
    final addedAt = _now();
    final added = <PlaylistEntry>[];
    for (var i = 0; i < trackIds.length; i++) {
      final id = await _db
          .into(_db.playlistEntries)
          .insert(
            PlaylistEntriesCompanion.insert(
              playlistId: playlistId,
              trackId: trackIds[i].value,
              position: start + i,
              addedAt: addedAt,
            ),
          );
      added.add(
        PlaylistEntry(
          id: id,
          playlistId: playlistId,
          trackId: trackIds[i],
          position: start + i,
          addedAt: addedAt,
        ),
      );
    }
    await _touch(playlistId, addedAt);
    return added;
  });

  @override
  Future<bool> move(int entryId, int to) => _db.transaction(() async {
    final entry = await _entryRow(entryId);
    if (entry == null) return false;
    final playlistId = entry.playlistId;
    final count = await _entryCount(playlistId);
    RangeError.checkValueInInterval(to, 0, count - 1, 'to');
    final from = entry.position;
    if (from == to) return true;

    await _setPosition(entryId, _movingPosition);
    if (from < to) {
      await _shift(playlistId, from: from + 1, until: to + 1, by: -1);
    } else {
      await _shift(playlistId, from: to, until: from, by: 1);
    }
    await _setPosition(entryId, to);
    await _touch(playlistId, _now());
    return true;
  });

  @override
  Future<bool> removeEntry(int entryId) => _db.transaction(() async {
    final entry = await _entryRow(entryId);
    if (entry == null) return false;
    final playlistId = entry.playlistId;
    final countBefore = await _entryCount(playlistId);

    await (_db.delete(
      _db.playlistEntries,
    )..where((e) => e.id.equals(entryId))).go();
    await _shift(
      playlistId,
      from: entry.position + 1,
      until: countBefore,
      by: -1,
    );
    await _touch(playlistId, _now());
    return true;
  });

  Future<PlaylistEntryRow?> _entryRow(int entryId) => (_db.select(
    _db.playlistEntries,
  )..where((e) => e.id.equals(entryId))).getSingleOrNull();

  Future<int> _entryCount(int playlistId) async {
    final count = _db.playlistEntries.id.count();
    final row =
        await (_db.selectOnly(_db.playlistEntries)
              ..addColumns([count])
              ..where(_db.playlistEntries.playlistId.equals(playlistId)))
            .getSingle();
    return row.read(count)!;
  }

  Future<void> _setPosition(int entryId, int position) =>
      (_db.update(_db.playlistEntries)..where((e) => e.id.equals(entryId)))
          .write(PlaylistEntriesCompanion(position: Value(position)));

  /// Adds [by] to the positions in [from]…[until] - 1 of [playlistId]'s
  /// entries: parks each at `-2 - newPosition` (unique, below
  /// [_movingPosition]), then flips every parked one back.
  Future<void> _shift(
    int playlistId, {
    required int from,
    required int until,
    required int by,
  }) async {
    if (from >= until) return;
    await _db.customUpdate(
      'UPDATE playlist_entries SET position = -2 - (position + ?) '
      'WHERE playlist_id = ? AND position >= ? AND position < ?',
      variables: [
        Variable.withInt(by),
        Variable.withInt(playlistId),
        Variable.withInt(from),
        Variable.withInt(until),
      ],
      updates: {_db.playlistEntries},
      updateKind: UpdateKind.update,
    );
    await _db.customUpdate(
      'UPDATE playlist_entries SET position = -2 - position '
      'WHERE playlist_id = ? AND position <= -2',
      variables: [Variable.withInt(playlistId)],
      updates: {_db.playlistEntries},
      updateKind: UpdateKind.update,
    );
  }

  Future<void> _touch(int playlistId, DateTime at) =>
      (_db.update(_db.playlists)..where((p) => p.id.equals(playlistId))).write(
        PlaylistsCompanion(updatedAt: Value(at)),
      );
}

Playlist _playlistFromRow(PlaylistRow row) => Playlist(
  id: row.id,
  name: row.name,
  description: row.description,
  coverPath: row.coverPath,
  isSmart: row.isSmart,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
);

PlaylistEntry _entryFromRow(PlaylistEntryRow row) => PlaylistEntry(
  id: row.id,
  playlistId: row.playlistId,
  trackId: MediaId.parse(row.trackId),
  position: row.position,
  addedAt: row.addedAt,
);
