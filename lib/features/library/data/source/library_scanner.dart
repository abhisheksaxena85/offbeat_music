import 'package:drift/drift.dart' show Batch, InsertMode;

import '../../../../core/database/app_database.dart';
import '../../domain/folder_rules.dart';
import '../../domain/media_id.dart';
import 'artwork_cache.dart';
import 'library_collections_sync.dart';
import 'library_rows.dart';
import 'music_source.dart';
import 'wav_artists.dart';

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
    this.artworkNotStored = 0,
    this.artworkChanged = const {},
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

  /// Albums whose artwork the source gave but that could not be stored
  /// (WI-052: storage full); the scan went on without it.
  final int artworkNotStored;

  /// Ids (`MediaId.value`) of the albums whose artwork thumbnails this scan
  /// stored or removed (BUG-017: screens showing them load them again).
  final Set<String> artworkChanged;

  /// True when the scan wrote tracks.
  bool get changed => added + updated + removed > 0;

  @override
  String toString() =>
      'ScanResult(${access.name}, ${full ? 'full' : 'incremental'}: '
      '+$added ~$updated -$removed =$unchanged skipped $skipped, '
      'left out $leftOut, '
      'artwork $artwork, not stored $artworkNotStored, $elapsed)';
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
/// - Regroups the songs whose WAV tags name an artist ([groupWavArtists],
///   ADR-015, WI-057) when tracks were written or removed; a WAV song read
///   again with its artist name unchanged keeps its artist id.
/// - Rebuilds albums, artists, genres and folders from the tracks with
///   their tag edits applied (ADR-010: an edited album or artist moves the
///   song, `LibraryCollectionsSync`), writing only rows that differ. A
///   scan that writes or removes no track skips this (WI-052: it read
///   every track again on each launch), unless an earlier scan stopped
///   between writing tracks and rebuilding: every track write or removal
///   also writes the `#collections-pending` row in the scan-marks table,
///   which the final rebuild removes, so the next scan repairs the
///   collections. Tag edits are never touched: a changed file keeps its
///   edits.
/// - Reads only the stored tracks' ids, dates, folders and ReplayGain flag
///   up front; full rows only for the tracks a batch delivers (WI-052).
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

  /// Whether the running scan has marked the collections pending.
  bool _pendingMarked = false;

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
    _pendingMarked = false;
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
      // Only what the baseline and the gone check need (WI-052: reading
      // every full row cost seconds on a phone with 10 000 tracks); full
      // rows are read per batch, for the delivered tracks only.
      final stored = await _readStoredKeys();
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
                for (final MapEntry(key: id, value: row) in stored.entries)
                  // An unreadable stored id is never listed, so it is removed.
                  ?MediaId.tryParse(id): row.dateModified,
              },
              marks: storedMarks,
              gainUnread: {
                for (final MapEntry(key: id, value: row) in stored.entries)
                  if (!row.replayGainRead) ?MediaId.tryParse(id),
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
      // Nothing written or removed, and no earlier scan left the
      // collections behind (WI-052): they still match the tracks (a tag
      // edit rebuilds them itself, `LibraryCollectionsSync`), so only the
      // marks are kept. Saves reading every track again on each launch.
      if (!baseline.isEmpty &&
          tally.added + tally.updated + gone.length == 0 &&
          !storedMarks.containsKey(_collectionsPending)) {
        await _syncMarks(storedMarks, end.marks);
        final result = ScanResult(
          access: access,
          full: false,
          elapsed: stopwatch.elapsed,
          unchanged: tally.unchanged,
          skipped: tally.skipped,
          leftOut: tally.leftOut,
          artwork: tally.artworkAlbums.length,
          artworkNotStored: tally.artworkNotStored,
          artworkChanged: Set.of(tally.artworkAlbums),
        );
        onFinished?.call(result);
        yield ScanFinished(result);
        return;
      }
      // WAV songs named by their tags join their artists (ADR-015).
      await groupWavArtists(_db);
      // Grouped with the tag edits applied (ADR-010).
      final grouped = await readGroupedTracks(_db);
      final collections = LibraryCollections.of([
        for (final track in grouped) track.row,
      ]);
      final albumsGone = await _syncCollectionsAndMarks(
        collections,
        storedMarks,
        end.marks,
      );
      final artworkRemoved = await _artwork.remove([
        ...albumArtworkGone(albumsGone, grouped),
        if (baseline.isEmpty)
          for (final id in collections.albums.keys)
            if (!tally.artworkAlbums.contains(id))
              if (MediaId.tryParse(id) case final album?
                  when album.source == MediaSource.mediaStore)
                album,
      ]);
      await copyEditedAlbumArtwork(_artwork, collections, grouped);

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
        artworkNotStored: tally.artworkNotStored,
        artworkChanged: {
          ...tally.artworkAlbums,
          for (final album in artworkRemoved) album.value,
        },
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
    Map<String, _StoredKey> stored,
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
            // WI-052: storage full leaves the album without artwork; the
            // scan goes on and counts it.
            if (await _artwork.put(albumId, artwork)) {
              tally.artworkAlbums.add(albumId.value);
            } else {
              tally.artworkNotStored++;
            }
          }
          final storedRows = await _readRows([
            for (final track in tracks)
              if (stored.containsKey(track.id.value)) track.id.value,
          ]);
          for (final track in tracks) {
            var row = trackRowFor(track);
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
            final old = storedRows[row.id];
            // ADR-015: a WAV song read again under the same artist name
            // keeps the group it has (a full rescan writes nothing new).
            if (old != null &&
                row.artistId.startsWith('${MediaSource.wav.prefix}:') &&
                old.artist == row.artist) {
              row = row.copyWith(artistId: old.artistId);
            }
            if (old == row) {
              tally.unchanged++;
              continue;
            }
            if (old == null && !stored.containsKey(row.id)) {
              tally.added++;
            } else {
              tally.updated++;
            }
            stored[row.id] = _storedKeyOf(row);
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

  /// The stored tracks' ids with what the baseline and the gone check need.
  Future<Map<String, _StoredKey>> _readStoredKeys() async {
    final t = _db.tracks;
    final query = _db.selectOnly(t)
      ..addColumns([t.id, t.dateModified, t.folderPath, t.replayGainRead]);
    return {
      for (final row in await query.get())
        row.read(t.id)!: (
          dateModified: row.read(t.dateModified)!,
          folderPath: row.read(t.folderPath),
          replayGainRead: row.read(t.replayGainRead)!,
        ),
    };
  }

  /// The stored rows of [ids], by id.
  Future<Map<String, TrackRow>> _readRows(List<String> ids) async {
    final rows = <String, TrackRow>{};
    for (var start = 0; start < ids.length; start += _deleteChunk) {
      final end = start + _deleteChunk < ids.length
          ? start + _deleteChunk
          : ids.length;
      final chunk = ids.sublist(start, end);
      final query = _db.select(_db.tracks)..where((t) => t.id.isIn(chunk));
      for (final row in await query.get()) {
        rows[row.id] = row;
      }
    }
    return rows;
  }

  /// Marks the collections as behind the tracks, in the same transaction
  /// as a track write or removal; the scan's final sync removes the mark
  /// (it is not a volume the source lists). A scan stopped in between
  /// leaves it, so the next scan rebuilds the collections even when it
  /// writes nothing itself.
  void _markCollectionsPending(Batch batch) {
    _pendingMarked = true;
    batch.insert(
      _db.libraryScanMarks,
      const LibraryScanMarkRow(
        volume: _collectionsPending,
        version: '',
        generation: 0,
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<void> _writeTracks(Iterable<TrackRow> rows) {
    // toCompanion(false): null values are written too, so an update clears
    // a value the file no longer has.
    final companions = [for (final row in rows) row.toCompanion(false)];
    return _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.tracks, companions);
      _markCollectionsPending(batch);
    });
  }

  Future<void> _deleteTracks(List<String> ids) => _db.batch((batch) {
    _markCollectionsPending(batch);
    for (var start = 0; start < ids.length; start += _deleteChunk) {
      final end = start + _deleteChunk < ids.length
          ? start + _deleteChunk
          : ids.length;
      final chunk = ids.sublist(start, end);
      batch.deleteWhere(_db.tracks, (t) => t.id.isIn(chunk));
    }
  });

  // Writes the scan marks that differ from the stored ones and removes the
  // ones that no longer exist (WI-052: a scan that changed no track).
  Future<void> _syncMarks(
    Map<String, VolumeMark> storedMarks,
    Map<String, VolumeMark> marks,
  ) async {
    final (toWrite, toRemove) = _marksDiff(storedMarks, marks);
    if (toWrite.isEmpty && toRemove.isEmpty) return;
    await _db.batch((batch) => _applyMarks(batch, toWrite, toRemove));
  }

  (List<LibraryScanMarkRow>, List<String>) _marksDiff(
    Map<String, VolumeMark> storedMarks,
    Map<String, VolumeMark> marks,
  ) => (
    [
      for (final MapEntry(key: volume, value: mark) in marks.entries)
        if (storedMarks[volume] != mark)
          LibraryScanMarkRow(
            volume: volume,
            version: mark.version,
            generation: mark.generation,
          ),
    ],
    [
      for (final volume in storedMarks.keys)
        if (!marks.containsKey(volume)) volume,
      if (_pendingMarked && !storedMarks.containsKey(_collectionsPending))
        _collectionsPending,
    ],
  );

  void _applyMarks(
    Batch batch,
    List<LibraryScanMarkRow> toWrite,
    List<String> toRemove,
  ) {
    if (toWrite.isNotEmpty) {
      batch.insertAllOnConflictUpdate(_db.libraryScanMarks, toWrite);
    }
    if (toRemove.isNotEmpty) {
      batch.deleteWhere(_db.libraryScanMarks, (t) => t.volume.isIn(toRemove));
    }
  }

  // Writes the collection rows and scan marks that differ from the stored
  // ones and removes the ones that no longer exist, in one transaction (none
  // when nothing differs). Returns the ids of the albums removed.
  Future<List<String>> _syncCollectionsAndMarks(
    LibraryCollections wanted,
    Map<String, VolumeMark> storedMarks,
    Map<String, VolumeMark> marks,
  ) async {
    final changes = await CollectionChanges.read(_db, wanted);
    final (marksToWrite, marksToRemove) = _marksDiff(storedMarks, marks);
    if (changes.isEmpty && marksToWrite.isEmpty && marksToRemove.isEmpty) {
      return const [];
    }

    await _db.batch((batch) {
      changes.apply(_db, batch);
      _applyMarks(batch, marksToWrite, marksToRemove);
    });
    return changes.albumsRemoved;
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

  /// Albums whose artwork could not be stored.
  int artworkNotStored = 0;
}

/// The scan-marks row that says the collections are behind the tracks
/// (see `LibraryScanner._markCollectionsPending`). MediaStore volume names
/// never start with `#`.
const String _collectionsPending = '#collections-pending';

/// What a scan keeps of each stored track until it reads the full row.
typedef _StoredKey = ({
  DateTime dateModified,
  String? folderPath,
  bool replayGainRead,
});

_StoredKey _storedKeyOf(TrackRow row) => (
  dateModified: row.dateModified,
  folderPath: row.folderPath,
  replayGainRead: row.replayGainRead,
);

final class _Pass {
  /// Set by the source's [SourceScanEnd].
  SourceScanEnd? end;

  /// Ids of delivered tracks the folder rules leave out.
  final Set<String> leftOut = {};
}
