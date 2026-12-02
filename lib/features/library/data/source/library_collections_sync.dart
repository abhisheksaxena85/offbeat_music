import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/media_id.dart';
import '../library_query_support.dart';
import 'artwork_cache.dart';
import 'library_rows.dart';

// Albums, artists, genres and folders rebuilt from the stored tracks with
// their tag edits applied (ADR-010, WI-046): by `LibraryScanner` at the end
// of a scan and by `TagEdits` after a tag edit is saved or reset.

/// A stored track as it is grouped: its row with the tag override applied
/// (title, artist, album, year, track number) and its effective album and
/// artist ids, plus the album id its file gives.
typedef GroupedTrack = ({TrackRow row, String fileAlbumId});

/// Every stored track as it is grouped.
Future<List<GroupedTrack>> readGroupedTracks(AppDatabase db) async {
  final rows = await db
      .customSelect(trackOnlySelectSql, readsFrom: {db.tracks, db.tagOverrides})
      .get();
  return [
    for (final row in rows)
      () {
        final data = row.data;
        final file = db.tracks.map(data);
        final o = data['o.track_id'] == null
            ? null
            : db.tagOverrides.map(data, tablePrefix: 'o');
        return (
          row: file.copyWith(
            title: o?.title ?? file.title,
            artist: o?.artist ?? file.artist,
            album: o?.album ?? file.album,
            year: Value(o?.year ?? file.year),
            trackNumber: Value(o?.trackNumber ?? file.trackNumber),
            albumId: row.read<String>('eff_album_id'),
            artistId: row.read<String>('eff_artist_id'),
          ),
          fileAlbumId: file.albumId,
        );
      }(),
  ];
}

/// The collection rows that differ from the stored ones: what to write and
/// what to remove.
final class CollectionChanges {
  CollectionChanges._(this._albums, this._artists, this._genres, this._folders);

  /// Compares [wanted] with the stored rows.
  static Future<CollectionChanges> read(
    AppDatabase db,
    LibraryCollections wanted,
  ) async => CollectionChanges._(
    _diff(await db.select(db.albums).get(), (r) => r.id, wanted.albums),
    _diff(await db.select(db.artists).get(), (r) => r.id, wanted.artists),
    _diff(await db.select(db.genres).get(), (r) => r.name, wanted.genres),
    _diff(await db.select(db.folders).get(), (r) => r.path, wanted.folders),
  );

  final _Diff<AlbumRow> _albums;
  final _Diff<ArtistRow> _artists;
  final _Diff<GenreRow> _genres;
  final _Diff<FolderRow> _folders;

  bool get isEmpty =>
      _albums.isEmpty &&
      _artists.isEmpty &&
      _genres.isEmpty &&
      _folders.isEmpty;

  /// Ids of the albums removed.
  List<String> get albumsRemoved => _albums.remove;

  /// Adds the writes and removals to [batch].
  void apply(AppDatabase db, Batch batch) {
    if (_albums.write.isNotEmpty) {
      batch.insertAllOnConflictUpdate(db.albums, [
        for (final row in _albums.write) row.toCompanion(false),
      ]);
    }
    if (_albums.remove.isNotEmpty) {
      batch.deleteWhere(db.albums, (t) => t.id.isIn(_albums.remove));
    }
    if (_artists.write.isNotEmpty) {
      batch.insertAllOnConflictUpdate(db.artists, [
        for (final row in _artists.write) row.toCompanion(false),
      ]);
    }
    if (_artists.remove.isNotEmpty) {
      batch.deleteWhere(db.artists, (t) => t.id.isIn(_artists.remove));
    }
    if (_genres.write.isNotEmpty) {
      batch.insertAllOnConflictUpdate(db.genres, [
        for (final row in _genres.write) row.toCompanion(false),
      ]);
    }
    if (_genres.remove.isNotEmpty) {
      batch.deleteWhere(db.genres, (t) => t.name.isIn(_genres.remove));
    }
    if (_folders.write.isNotEmpty) {
      batch.insertAllOnConflictUpdate(db.folders, [
        for (final row in _folders.write) row.toCompanion(false),
      ]);
    }
    if (_folders.remove.isNotEmpty) {
      batch.deleteWhere(db.folders, (t) => t.path.isIn(_folders.remove));
    }
  }
}

/// The albums of [removed] whose artwork can go: those no stored song's
/// file names any more. An album emptied by tag edits keeps its artwork,
/// for the albums the edits made from it and for a reset (ADR-010).
List<MediaId> albumArtworkGone(
  Iterable<String> removed,
  List<GroupedTrack> tracks,
) {
  final named = {for (final track in tracks) track.fileAlbumId};
  return [
    for (final id in removed)
      if (!named.contains(id)) ?MediaId.tryParse(id),
  ];
}

/// Gives every album made by tag edits (`tag:` ids, ADR-010) the artwork
/// of its first song's file album, from [tracks] grouped into [collections].
Future<void> copyEditedAlbumArtwork(
  ArtworkCache artwork,
  LibraryCollections collections,
  List<GroupedTrack> tracks,
) async {
  final fileAlbumOf = {
    for (final track in tracks) track.row.id: track.fileAlbumId,
  };
  for (final MapEntry(key: albumId, value: firstTrack)
      in collections.firstTracks.entries) {
    final album = MediaId.tryParse(albumId);
    final from = MediaId.tryParse(fileAlbumOf[firstTrack] ?? '');
    if (album?.source != MediaSource.tag || from == null) continue;
    await artwork.copy(from, album!);
  }
}

/// Rebuilds the collections outside a scan (after a tag edit).
final class LibraryCollectionsSync {
  LibraryCollectionsSync(this._db, this._artwork);

  final AppDatabase _db;
  final Future<ArtworkCache> Function() _artwork;

  /// Writes the collection rows that differ from the tracks as grouped now
  /// (in one transaction, so two rebuilds never mix), removes the artwork of
  /// albums gone and gives albums made by edits their artwork.
  Future<void> rebuild() async {
    final (tracks, collections, removed) = await _db.transaction(() async {
      final tracks = await readGroupedTracks(_db);
      final collections = LibraryCollections.of([
        for (final track in tracks) track.row,
      ]);
      final changes = await CollectionChanges.read(_db, collections);
      if (!changes.isEmpty) {
        await _db.batch((batch) => changes.apply(_db, batch));
      }
      return (tracks, collections, changes.albumsRemoved);
    });
    final artwork = await _artwork();
    await artwork.remove(albumArtworkGone(removed, tracks));
    await copyEditedAlbumArtwork(artwork, collections, tracks);
  }
}

final class _Diff<R> {
  const _Diff(this.write, this.remove);

  final List<R> write;
  final List<String> remove;

  bool get isEmpty => write.isEmpty && remove.isEmpty;
}

_Diff<R> _diff<R>(
  List<R> stored,
  String Function(R row) keyOf,
  Map<String, R> wanted,
) {
  final storedByKey = {for (final row in stored) keyOf(row): row};
  return _Diff(
    [
      for (final MapEntry(:key, :value) in wanted.entries)
        if (storedByKey[key] != value) value,
    ],
    [
      for (final key in storedByKey.keys)
        if (!wanted.containsKey(key)) key,
    ],
  );
}
