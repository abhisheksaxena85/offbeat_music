import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../domain/media_id.dart';
import '../domain/tag_override.dart';
import '../domain/track.dart';
import '../domain/track_repository.dart';
import 'library_query_support.dart';
import 'track_rows.dart';

/// [TrackRepository] on the `tracks` and `tag_overrides` tables.
///
/// Every read joins the track's override, applies it with
/// [TagOverride.applyTo] and groups the track in its effective album and
/// artist (ADR-010, `library_query_support.dart`).
class DriftTrackRepository implements TrackRepository {
  DriftTrackRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(Track track) =>
      _db.into(_db.tracks).insertOnConflictUpdate(_trackToRow(track));

  @override
  Future<Track?> byId(MediaId id) async {
    final row = await _byId(id).getSingleOrNull();
    return row == null ? null : readSelectedTrack(_db, row);
  }

  @override
  Stream<Track?> watchById(MediaId id) =>
      _byId(id)
          .watchSingleOrNull()
          .map((row) => row == null ? null : readSelectedTrack(_db, row));

  @override
  Future<Track?> fileTrack(MediaId id) async {
    final row = await (_db.select(
      _db.tracks,
    )..where((t) => t.id.equals(id.value))).getSingleOrNull();
    return row == null ? null : trackFromRow(row);
  }

  @override
  Future<List<Track>> all() async {
    final rows = await _db
        .customSelect(
          trackOnlySelectSql,
          readsFrom: {_db.tracks, _db.tagOverrides},
        )
        .get();
    return [for (final row in rows) readSelectedTrack(_db, row)];
  }

  @override
  Future<bool> delete(MediaId id) async {
    final removed = await (_db.delete(
      _db.tracks,
    )..where((t) => t.id.equals(id.value))).go();
    return removed > 0;
  }

  @override
  Future<TagOverride?> overrideFor(MediaId trackId) async {
    final row = await (_db.select(
      _db.tagOverrides,
    )..where((o) => o.trackId.equals(trackId.value))).getSingleOrNull();
    return row == null ? null : overrideFromRow(row);
  }

  @override
  Future<void> saveOverride(TagOverride override) => _db
      .into(_db.tagOverrides)
      .insertOnConflictUpdate(_overrideToRow(override));

  @override
  Future<bool> deleteOverride(MediaId trackId) async {
    final removed = await (_db.delete(
      _db.tagOverrides,
    )..where((o) => o.trackId.equals(trackId.value))).go();
    return removed > 0;
  }

  // The track with its override and effective album and artist (ADR-010).
  Selectable<QueryRow> _byId(MediaId id) => _db.customSelect(
    '$trackOnlySelectSql WHERE t.id = ?1',
    variables: [Variable.withString(id.value)],
    readsFrom: {_db.tracks, _db.tagOverrides},
  );
}

// Every nullable column is passed as a present value, so an update also
// clears the values that became null.
TracksCompanion _trackToRow(Track track) => TracksCompanion.insert(
  id: track.id.value,
  uri: track.uri,
  title: track.title,
  artist: track.artist,
  artistId: track.artistId.value,
  album: track.album,
  albumId: track.albumId.value,
  albumArtist: Value(track.albumArtist),
  genre: Value(track.genre),
  trackNumber: Value(track.trackNumber),
  discNumber: Value(track.discNumber),
  year: Value(track.year),
  durationMs: track.duration.inMilliseconds,
  folderPath: Value(track.folderPath),
  fileName: Value(track.fileName),
  mimeType: Value(track.mimeType),
  sizeBytes: Value(track.sizeBytes),
  bitrate: Value(track.bitrate),
  sampleRate: Value(track.sampleRate),
  bitsPerSample: Value(track.bitsPerSample),
  dateAdded: storedDateTime(track.dateAdded),
  dateModified: storedDateTime(track.dateModified),
  artworkPath: Value(track.artworkPath),
  replayGainTrackDb: Value(track.replayGain.trackGainDb),
  replayGainTrackPeak: Value(track.replayGain.trackPeak),
  replayGainAlbumDb: Value(track.replayGain.albumGainDb),
  replayGainAlbumPeak: Value(track.replayGain.albumPeak),
);

TagOverridesCompanion _overrideToRow(TagOverride override) =>
    TagOverridesCompanion.insert(
      trackId: override.trackId.value,
      title: Value(override.title),
      artist: Value(override.artist),
      album: Value(override.album),
      year: Value(override.year),
      trackNumber: Value(override.trackNumber),
      artworkPath: Value(override.artworkPath),
      updatedAt: storedDateTime(override.updatedAt),
    );
