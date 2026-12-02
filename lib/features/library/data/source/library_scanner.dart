import '../../../../core/database/app_database.dart';
import '../../domain/folder_rules.dart';
import '../../domain/media_id.dart';
import 'artwork_cache.dart';
import 'library_rows.dart';
import 'music_source.dart';

/// One step of [LibraryScanner.scan].
sealed class ScanEvent {
  const ScanEvent();
}

/// How far the scan is. Sent after every batch the source delivers.
final class ScanProgress extends ScanEvent {
  const ScanProgress({required this.read, required this.written, this.total});

  /// Items received from the source in this pass (used and skipped).
  final int read;

  /// Items this pass will deliver, when the source knows.
  final int? total;

  /// Tracks added or changed in the database so far, over the whole scan.
  final int written;

  @override
  String toString() =>
      'ScanProgress($read / ${total ?? '?'}, $written written)';
}

/// The scan is over; always the last event of a scan that did not fail.
final class ScanFinished extends ScanEvent {
  const ScanFinished(this.result);

  final ScanResult result;

  @override
  String toString() => 'ScanFinished($result)';
}

/// What a scan did.
final class ScanResult {
  const ScanResult({
    required this.access,
    required this.full,
    required this.elapsed,
    this.added = 0,
    this.updated = 0,
    this.removed = 0,
    this.unchanged = 0,
    this.skipped = 0,
    this.leftOut = 0,
    this.artwork = 0,
  });

  /// The access the scan ran with. When it is `denied` or `revoked`, nothing
  /// was read or written.
  final MusicAccess access;

  /// True when every item was read (first scan, or a forced full scan);
  /// false for an incremental scan.
  final bool full;

  final Duration elapsed;

  /// Tracks new to the database.
  final int added;

  /// Stored tracks whose values changed.
  final int updated;

  /// Stored tracks the source no longer has, or that the folder rules now
  /// leave out (WI-045).
  final int removed;

  /// Delivered tracks identical to the stored ones (nothing written).
  final int unchanged;

  /// Items the source read but could not use.
  final int skipped;

  /// Delivered tracks in folders the folder rules leave out (not stored).
  final int leftOut;

  /// Albums whose artwork thumbnails were stored.
  final int artwork;

  /// True when the scan wrote tracks.
  bool get changed => added + updated + removed > 0;

  @override
  String toString() =>
      'ScanResult(${access.name}, ${full ? 'full' : 'incremental'}: '
      '+$added ~$updated -$removed =$unchanged skipped $skipped, '
      'left out $leftOut, '
      'artwork $artwork, $elapsed)';
}

/// Fills the library tables from a [MusicSource] (WI-022, ADR-004/005).
///
/// - Reads the stored tracks and scan marks once and asks the source only
///   for items that are new or changed: a `DATE_MODIFIED` different from the
///   stored track's, or (Android 11+) a `GENERATION_MODIFIED` past the
///   volume's mark ([ScanBaseline.needsRead]); also, once, the tracks
///   stored before schema v6, whose ReplayGain tags were never read
///   ([ScanBaseline.gainUnread], WI-042). Writes only tracks whose
///   values differ, in batches of [writeBatchSize] (one transaction each). A
///   rescan with no changes writes nothing.
/// - Removes stored tracks the source no longer lists. Their tag edits,
///   lyrics, likes, playlist entries and history stay (no foreign keys), so
///   a track that comes back gets them back.
/// - Rebuilds albums, artists, genres and folders from the tracks, writing
///   only rows that differ (so it also repairs them after an interrupted
///   scan).
/// - Keeps the source's volume marks after a completed scan, with the
///   collections (only marks that differ are written).
/// - Keeps album artwork thumbnails in an [ArtworkCache]: the artwork a
///   batch brings is stored before the batch's tracks. Thumbnails of albums
///   that are gone are removed; after a full read (first scan, or
///   `full: true`), so are those of albums none of whose files has a
///   picture any more. An incremental scan keeps an album's thumbnails when
///   the tracks it read had no picture (the others may).
/// - Holds only the music the folder rules allow ([folderRules], read when
///   a scan starts; WI-045): a delivered track in a folder left out is not
///   stored, and stored tracks in such folders are removed with the gone
///   ones. A track taken back in is new to the database, so the next scan
///   reads it (a rule change runs one). The scanner remembers the date of
///   each item it left out, so later scans by the same scanner (one per
///   app run) do not read it again while it is unchanged and still left
///   out; a full scan forgets them.
/// - A scan stopped part-way (error, or the listener cancels) keeps the
///   batches already written, removes nothing and keeps the old marks; the
///   next scan picks up the rest, because what was not stored still differs.
///
/// One scan at a time per scanner.
class LibraryScanner {
  LibraryScanner(
    this._db,
    this._source, {
    required this._artwork,
    this.writeBatchSize = 250,
    this.onFinished,
    this.folderRules,
  }) : assert(writeBatchSize > 0);

  /// The folder rules a scan follows (S-24 include / exclude, WI-045), read
  /// once when it starts; none (every folder) when null.
  final FolderRules Function()? folderRules;

  /// Called once a scan that could read the music has written everything,
  /// just before its [ScanFinished] (WI-039: Settings shows when the
  /// library was last scanned). Not called without access or on failure.
  final void Function(ScanResult result)? onFinished;

  final AppDatabase _db;
  final MusicSource _source;
  final ArtworkCache _artwork;

  /// Tracks written per transaction.
  final int writeBatchSize;

  /// Ids per `IN (...)` list when removing tracks.
  static const int _deleteChunk = 500;

  bool _running = false;

  /// Items the folder rules left out, by id: their date and folder, as
  /// last read. Counted as stored in the baseline so they are not read
  /// again (WI-045); dropped when the rules take them back in.
  final Map<MediaId, ({DateTime dateModified, String? folderPath})> _leftOut =
      {};

  /// The current access, without asking the user. `denied` becomes
  /// `revoked` when the library holds tracks from an earlier scan.
  Future<MusicAccess> checkAccess() async =>
      _withHistory(await _source.checkAccess());

  /// Asks the user for access (WI-026 Music access screen). `denied` becomes
  /// `revoked` when the library holds tracks from an earlier scan.
  Future<MusicAccess> requestAccess() async =>
      _withHistory(await _source.requestAccess());

  /// Scans the library: [ScanProgress] events, then one [ScanFinished].
  ///
  /// [full] reads every item instead of only the changed ones (a "rescan"
  /// action). Without access, finishes at once with the `denied` or
  /// `revoked` result and touches nothing. Source failures arrive as errors
  /// on the stream. Listening while another scan runs gives a [StateError].
  Stream<ScanEvent> scan({bool full = false}) async* {
    if (_running) {
      throw StateError('A library scan is already running');
    }
    _running = true;
    try {
      final stopwatch = Stopwatch()..start();
      final access = await checkAccess();
      if (!access.canRead) {
        yield ScanFinished(
          ScanResult(access: access, full: false, elapsed: stopwatch.elapsed),
        );
        return;
      }

      final rules = folderRules?.call() ?? FolderRules.none;
      if (full) _leftOut.clear();
      _leftOut.removeWhere((_, item) => rules.allows(item.folderPath));
      final stored = <String, TrackRow>{
        for (final row in await _db.select(_db.tracks).get()) row.id: row,
      };
      final storedMarks = {
        for (final row in await _db.select(_db.libraryScanMarks).get())
          row.volume: VolumeMark(
            version: row.version,
            generation: row.generation,
          ),
      };
      final baseline = full || (stored.isEmpty && _leftOut.isEmpty)
          ? ScanBaseline.empty
          : ScanBaseline(
              dateModified: {
                for (final MapEntry(:key, :value) in _leftOut.entries)
                  key: value.dateModified,
                for (final row in stored.values)
                  // An unreadable stored id is never listed, so it is removed.
                  ?MediaId.tryParse(row.id): row.dateModified,
              },
              marks: storedMarks,
              gainUnread: {
                for (final row in stored.values)
                  if (!row.replayGainRead) ?MediaId.tryParse(row.id),
              },
            );
      final tally = _Tally();
      final pass = _Pass();
      yield* _runPass(baseline, pass, stored, tally, rules);
      final end = pass.end!;

      final present = end.presentIds.toSet();
      _leftOut.removeWhere((id, _) => !present.contains(id));
      final presentValues = {for (final id in present) id.value};
      final gone = <String>[];
      for (final MapEntry(key: id, value: row) in stored.entries) {
        if (!presentValues.contains(id) || pass.leftOut.contains(id)) {
          gone.add(id);
        } else if (!rules.allows(row.folderPath)) {
          // Stored before its folder was left out: remembered as left out.
          gone.add(id);
          final mediaId = MediaId.tryParse(id);
          if (mediaId != null) {
            _leftOut[mediaId] = (
              dateModified: row.dateModified,
              folderPath: row.folderPath,
            );
          }
        }
      }
      if (gone.isNotEmpty) {
        await _deleteTracks(gone);
        gone.forEach(stored.remove);
      }
      final collections = LibraryCollections.of(stored.values);
      final albumsGone = await _syncCollectionsAndMarks(
        collections,
        storedMarks,
        end.marks,
      );
      await _artwork.remove([
        for (final id in albumsGone) ?MediaId.tryParse(id),
        if (baseline.isEmpty)
          for (final id in collections.albums.keys)
            if (!tally.artworkAlbums.contains(id)) ?MediaId.tryParse(id),
      ]);

      final result = ScanResult(
        access: access,
        full: baseline.isEmpty,
        elapsed: stopwatch.elapsed,
        added: tally.added,
        updated: tally.updated,
        removed: gone.length,
        unchanged: tally.unchanged,
        skipped: tally.skipped,
        leftOut: tally.leftOut,
        artwork: tally.artworkAlbums.length,
      );
      onFinished?.call(result);
      yield ScanFinished(result);
    } finally {
      _running = false;
    }
  }

  // Reads the changed items from the source, writing changed tracks in
  // batches. Leaves [pass.end] set, or throws.
  Stream<ScanProgress> _runPass(
    ScanBaseline baseline,
    _Pass pass,
    Map<String, TrackRow> stored,
    _Tally tally,
    FolderRules rules,
  ) async* {
    final pending = <String, TrackRow>{};
    var read = 0;
    int? total;
    await for (final event in _source.scan(baseline: baseline)) {
      switch (event) {
        case SourceTracks(:final tracks, :final skipped):
          if (pass.end != null) {
            throw const MusicSourceException('Items arrived after scan end');
          }
          total = event.total ?? total;
          read += tracks.length + skipped;
          tally.skipped += skipped;
          // Before the tracks: a scan stopped in between stores the artwork
          // again next time, because the tracks still differ.
          for (final MapEntry(key: albumId, value: artwork)
              in event.albumArtwork.entries) {
            await _artwork.put(albumId, artwork);
            tally.artworkAlbums.add(albumId.value);
          }
          for (final track in tracks) {
            final row = trackRowFor(track);
            if (!rules.allows(row.folderPath)) {
              // Left out; a stored copy (moved here) is removed at the end.
              tally.leftOut++;
              pass.leftOut.add(row.id);
              _leftOut[track.id] = (
                dateModified: track.dateModified,
                folderPath: track.folderPath,
              );
              continue;
            }
            _leftOut.remove(track.id);
            final old = stored[row.id];
            if (old == row) {
              tally.unchanged++;
              continue;
            }
            if (old == null) {
              tally.added++;
            } else {
              tally.updated++;
            }
            stored[row.id] = row;
            pending[row.id] = row;
            if (pending.length >= writeBatchSize) {
              await _writeTracks(pending.values);
              pending.clear();
            }
          }
          yield ScanProgress(
            read: read,
            total: total,
            written: tally.added + tally.updated - pending.length,
          );
        case SourceScanEnd():
          if (pass.end != null) {
            throw const MusicSourceException('Scan end arrived twice');
          }
          pass.end = event;
      }
    }
    if (pending.isNotEmpty) {
      await _writeTracks(pending.values);
      pending.clear();
      yield ScanProgress(
        read: read,
        total: total,
        written: tally.added + tally.updated,
      );
    }
    if (pass.end == null) {
      throw const MusicSourceException(
        'The source ended the scan without listing its items',
      );
    }
  }

  Future<MusicAccess> _withHistory(MusicAccess access) async {
    if (access != MusicAccess.denied) return access;
    final query = _db.selectOnly(_db.tracks)
      ..addColumns([_db.tracks.id])
      ..limit(1);
    final any = await query.getSingleOrNull();
    return any == null ? MusicAccess.denied : MusicAccess.revoked;
  }

  Future<void> _writeTracks(Iterable<TrackRow> rows) {
    // toCompanion(false): null values are written too, so an update clears
    // a value the file no longer has.
    final companions = [for (final row in rows) row.toCompanion(false)];
    return _db.batch(
      (batch) => batch.insertAllOnConflictUpdate(_db.tracks, companions),
    );
  }

  Future<void> _deleteTracks(List<String> ids) => _db.batch((batch) {
    for (var start = 0; start < ids.length; start += _deleteChunk) {
      final end = start + _deleteChunk < ids.length
          ? start + _deleteChunk
          : ids.length;
      final chunk = ids.sublist(start, end);
      batch.deleteWhere(_db.tracks, (t) => t.id.isIn(chunk));
    }
  });

  // Writes the collection rows and scan marks that differ from the stored
  // ones and removes the ones that no longer exist, in one transaction (none
  // when nothing differs). Returns the ids of the albums removed.
  Future<List<String>> _syncCollectionsAndMarks(
    LibraryCollections wanted,
    Map<String, VolumeMark> storedMarks,
    Map<String, VolumeMark> marks,
  ) async {
    final albums = await _db.select(_db.albums).get();
    final artists = await _db.select(_db.artists).get();
    final genres = await _db.select(_db.genres).get();
    final folders = await _db.select(_db.folders).get();

    final albumDiff = _diff(albums, (r) => r.id, wanted.albums);
    final artistDiff = _diff(artists, (r) => r.id, wanted.artists);
    final genreDiff = _diff(genres, (r) => r.name, wanted.genres);
    final folderDiff = _diff(folders, (r) => r.path, wanted.folders);
    final marksToWrite = [
      for (final MapEntry(key: volume, value: mark) in marks.entries)
        if (storedMarks[volume] != mark)
          LibraryScanMarkRow(
            volume: volume,
            version: mark.version,
            generation: mark.generation,
          ),
    ];
    final marksToRemove = [
      for (final volume in storedMarks.keys)
        if (!marks.containsKey(volume)) volume,
    ];
    if (albumDiff.isEmpty &&
        artistDiff.isEmpty &&
        genreDiff.isEmpty &&
        folderDiff.isEmpty &&
        marksToWrite.isEmpty &&
        marksToRemove.isEmpty) {
      return const [];
    }

    await _db.batch((batch) {
      if (albumDiff.write.isNotEmpty) {
        batch.insertAllOnConflictUpdate(_db.albums, [
          for (final row in albumDiff.write) row.toCompanion(false),
        ]);
      }
      if (albumDiff.remove.isNotEmpty) {
        batch.deleteWhere(_db.albums, (t) => t.id.isIn(albumDiff.remove));
      }
      if (artistDiff.write.isNotEmpty) {
        batch.insertAllOnConflictUpdate(_db.artists, [
          for (final row in artistDiff.write) row.toCompanion(false),
        ]);
      }
      if (artistDiff.remove.isNotEmpty) {
        batch.deleteWhere(_db.artists, (t) => t.id.isIn(artistDiff.remove));
      }
      if (genreDiff.write.isNotEmpty) {
        batch.insertAllOnConflictUpdate(_db.genres, [
          for (final row in genreDiff.write) row.toCompanion(false),
        ]);
      }
      if (genreDiff.remove.isNotEmpty) {
        batch.deleteWhere(_db.genres, (t) => t.name.isIn(genreDiff.remove));
      }
      if (folderDiff.write.isNotEmpty) {
        batch.insertAllOnConflictUpdate(_db.folders, [
          for (final row in folderDiff.write) row.toCompanion(false),
        ]);
      }
      if (folderDiff.remove.isNotEmpty) {
        batch.deleteWhere(_db.folders, (t) => t.path.isIn(folderDiff.remove));
      }
      if (marksToWrite.isNotEmpty) {
        batch.insertAllOnConflictUpdate(_db.libraryScanMarks, marksToWrite);
      }
      if (marksToRemove.isNotEmpty) {
        batch.deleteWhere(
          _db.libraryScanMarks,
          (t) => t.volume.isIn(marksToRemove),
        );
      }
    });
    return albumDiff.remove;
  }
}

/// Counts over a whole scan.
final class _Tally {
  int added = 0;
  int updated = 0;
  int unchanged = 0;
  int skipped = 0;
  int leftOut = 0;

  /// Ids (`MediaId.value`) of the albums whose artwork was stored.
  final Set<String> artworkAlbums = {};
}

final class _Pass {
  /// Set by the source's [SourceScanEnd].
  SourceScanEnd? end;

  /// Ids of delivered tracks the folder rules leave out.
  final Set<String> leftOut = {};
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
