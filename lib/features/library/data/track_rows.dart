import '../../../core/database/app_database.dart';
import '../domain/media_id.dart';
import '../domain/replay_gain.dart';
import '../domain/tag_override.dart';
import '../domain/track.dart';

// Row → domain mapping for tracks and tag overrides, shared by the
// repositories and queries of this folder. Writes stay with
// DriftTrackRepository.

/// The track in [row] as the file's tags have it (no override).
Track trackFromRow(TrackRow row) => Track(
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
  replayGain: replayGainOfRow(row),
);

/// The ReplayGain values stored in [row] ([ReplayGain.none] for none).
ReplayGain replayGainOfRow(TrackRow row) {
  final gain = ReplayGain(
    trackGainDb: row.replayGainTrackDb,
    trackPeak: row.replayGainTrackPeak,
    albumGainDb: row.replayGainAlbumDb,
    albumPeak: row.replayGainAlbumPeak,
  );
  return gain == ReplayGain.none ? ReplayGain.none : gain;
}

TagOverride overrideFromRow(TagOverrideRow row) => TagOverride(
  trackId: MediaId.parse(row.trackId),
  title: row.title,
  artist: row.artist,
  album: row.album,
  year: row.year,
  trackNumber: row.trackNumber,
  artworkPath: row.artworkPath,
  updatedAt: row.updatedAt,
);

/// The track in [row] with [override] applied, if there is one.
Track readTrack(TrackRow row, TagOverrideRow? override) {
  final track = trackFromRow(row);
  return override == null ? track : overrideFromRow(override).applyTo(track);
}
