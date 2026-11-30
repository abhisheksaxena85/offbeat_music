import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../domain/media_id.dart';
import '../domain/tag_override.dart';
import '../domain/track.dart';
import '../domain/track_repository.dart';

/// [TrackRepository] on the `tracks` and `tag_overrides` tables.
///
/// Every read joins the track's override and applies it with
/// [TagOverride.applyTo].
class DriftTrackRepository implements TrackRepository {
  DriftTrackRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(Track track) =>
      _db.into(_db.tracks).insertOnConflictUpdate(_trackToRow(track));

  @override
  Future<Track?> byId(MediaId id) async {
    final query = _tracksWithOverrides()..where(_db.tracks.id.equals(id.value));
    final row = await query.getSingleOrNull();
    return row == null ? null : _readTrack(row);
  }

  @override
  Future<List<Track>> all() async {
    final rows = await _tracksWithOverrides().get();
    return [for (final row in rows) _readTrack(row)];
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
    return row == null ? null : _overrideFromRow(row);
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

  JoinedSelectStatement<HasResultSet, dynamic> _tracksWithOverrides() =>
      _db.select(_db.tracks).join([
        leftOuterJoin(
          _db.tagOverrides,
          _db.tagOverrides.trackId.equalsExp(_db.tracks.id),
        ),
      ]);

  Track _readTrack(TypedResult row) {
    final track = _trackFromRow(row.readTable(_db.tracks));
    final override = row.readTableOrNull(_db.tagOverrides);
    return override == null ? track : _overrideFromRow(override).applyTo(track);
  }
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
);

Track _trackFromRow(TrackRow row) => Track(
  id: MediaId.parse(row.id),
  uri: row.uri,
  title: row.title,
  artist: row.artist,
  artistId: MediaId.parse(row.artistId),
  album: row.album,
  albumId: MediaId.parse(row.albumId),
  albumArtist: row.albumArtist,
  genre: row.genre,
  trackNumber: row.trackNumber,
  discNumber: row.discNumber,
  year: row.year,
  duration: Duration(milliseconds: row.durationMs),
  folderPath: row.folderPath,
  fileName: row.fileName,
  mimeType: row.mimeType,
  sizeBytes: row.sizeBytes,
  bitrate: row.bitrate,
  sampleRate: row.sampleRate,
  bitsPerSample: row.bitsPerSample,
  dateAdded: row.dateAdded,
  dateModified: row.dateModified,
  artworkPath: row.artworkPath,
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

TagOverride _overrideFromRow(TagOverrideRow row) => TagOverride(
  trackId: MediaId.parse(row.trackId),
  title: row.title,
  artist: row.artist,
  album: row.album,
  year: row.year,
  trackNumber: row.trackNumber,
  artworkPath: row.artworkPath,
  updatedAt: row.updatedAt,
);
