import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/folder_tree.dart';
import '../domain/track.dart';
import '../domain/library_sort.dart';
import 'library_query_support.dart';

/// [FolderTree] on the `folders` and `tracks` tables.
///
/// Paths are volume first (`external_primary/Music/A`); a volume's top
/// folder has no `/`. "Below a folder" is matched with a range on the path
/// (`path >= 'P/' AND path < 'P0'`, `0` being the character after `/`), which
/// uses the primary key and the `tracks_folder_path` index and, unlike
/// `LIKE`, is case-sensitive and treats `%` and `_` as text.
class DriftFolderTree implements FolderTree {
  DriftFolderTree(this._db);

  final AppDatabase _db;

  @override
  Stream<List<FolderRoot>> roots() =>
      _watchNodes("instr(c.path, '/') = 0", const []).map((nodes) {
        final removable = [
          for (final node in nodes)
            if (node.path != StorageVolume.internalId) node.path,
        ];
        final roots = [
          for (final node in nodes)
            FolderRoot(
              volume: StorageVolume.of(node.path, removable),
              folder: node,
            ),
        ]..sort(_volumeOrder);
        return roots;
      });

  @override
  Stream<FolderContents?> contents(String path) =>
      _watchNodes(
        "c.path >= ?1 || '/' AND c.path < ?1 || '0' "
        "AND instr(substr(c.path, length(?1) + 2), '/') = 0",
        [Variable.withString(path)],
      ).asyncMap((children) async {
        final exists =
            await (_db.selectOnly(_db.folders)
                  ..addColumns([_db.folders.path])
                  ..where(_db.folders.path.equals(path)))
                .getSingleOrNull();
        if (exists == null) return null;

        final volumeId = path.split('/').first;
        final removable = await _removableVolumeIds();
        final tracks = await _db
            .customSelect(
              '$trackSelectSql WHERE t.folder_path = ?1',
              variables: [Variable.withString(path)],
            )
            .get();
        final text = TextOrder();
        final listed = [
          for (final row in tracks) readListedTrack(_db, row).track,
        ]..sort((a, b) => _fileOrder(a, b, text));
        return FolderContents(
          volume: StorageVolume.of(volumeId, removable),
          path: path,
          folders: [...children]..sort((a, b) => text(a.name, b.name)),
          tracks: listed,
        );
      });

  @override
  Future<List<Track>> tracksBelow(String path) async {
    final rows = await _db
        .customSelect(
          '$trackSelectSql WHERE t.folder_path = ?1 '
          "OR (t.folder_path >= ?1 || '/' AND t.folder_path < ?1 || '0')",
          variables: [Variable.withString(path)],
        )
        .get();
    final text = TextOrder();
    // Folder by folder, segment by segment (a folder's own tracks before
    // its subfolders'), then as `contents` lists a folder's tracks.
    final tracks = [for (final row in rows) readListedTrack(_db, row).track]
      ..sort((a, b) {
        final aSegments = a.folderPath!.split('/');
        final bSegments = b.folderPath!.split('/');
        for (var i = 0; i < aSegments.length && i < bSegments.length; i++) {
          final order = text(aSegments[i], bSegments[i]);
          if (order != 0) return order;
          final exact = aSegments[i].compareTo(bSegments[i]);
          if (exact != 0) return exact;
        }
        if (aSegments.length != bSegments.length) {
          return aSegments.length.compareTo(bSegments.length);
        }
        return _fileOrder(a, b, text);
      });
    return tracks;
  }

  Future<List<String>> _removableVolumeIds() async {
    final rows = await _db
        .customSelect(
          "SELECT path FROM folders WHERE instr(path, '/') = 0 AND path != ?1",
          variables: [Variable.withString(StorageVolume.internalId)],
        )
        .get();
    return [for (final row in rows) row.read<String>('path')];
  }

  // The folders `c` matching [filter], each with the tracks, subfolders and
  // sole artist below it. Re-runs when folders, tracks or overrides change.
  Stream<List<FolderNode>> _watchNodes(
    String filter,
    List<Variable<Object>> variables,
  ) => _db
      .customSelect(
        '''
SELECT c.path AS path,
  (SELECT COUNT(*) FROM tracks t
     WHERE t.folder_path = c.path
        OR (t.folder_path >= c.path || '/' AND t.folder_path < c.path || '0'))
    AS track_count,
  (SELECT COUNT(*) FROM folders f
     WHERE f.path >= c.path || '/' AND f.path < c.path || '0'
       AND instr(substr(f.path, length(c.path) + 2), '/') = 0)
    AS folder_count,
  (SELECT CASE WHEN COUNT(DISTINCT COALESCE(o.artist, t.artist)) = 1
            THEN MIN(COALESCE(o.artist, t.artist)) END
     FROM tracks t LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE t.folder_path = c.path
        OR (t.folder_path >= c.path || '/' AND t.folder_path < c.path || '0'))
    AS sole_artist
FROM folders c
WHERE $filter''',
        variables: variables,
        readsFrom: {_db.folders, _db.tracks, _db.tagOverrides},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            FolderNode(
              path: row.read<String>('path'),
              trackCount: row.read<int>('track_count'),
              folderCount: row.read<int>('folder_count'),
              soleArtist: row.readNullable<String>('sole_artist'),
            ),
        ],
      );
}

// A folder's tracks: A to Z by file name (title when it is unknown).
int _fileOrder(Track a, Track b, TextOrder text) => thenBy([
  () => text(a.fileName ?? a.title, b.fileName ?? b.title),
  () => a.id.value.compareTo(b.id.value),
]);

// Internal storage first, then removable volumes by id (= by number).
int _volumeOrder(FolderRoot a, FolderRoot b) => thenBy([
  () => a.volume.kind.index.compareTo(b.volume.kind.index),
  () => a.volume.id.compareTo(b.volume.id),
]);
