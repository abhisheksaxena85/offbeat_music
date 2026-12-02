import '../../../../core/database/app_database.dart';
import '../../../../core/database/stored_date_time.dart';
import '../../domain/track.dart';

// Row-level helpers for LibraryScanner. The scanner compares and writes rows
// directly so it can batch writes and skip unchanged tracks; the domain
// mapping for reads is in `../track_rows.dart` (a test checks that a track
// written here reads back equal through DriftTrackRepository).

/// [track] as a `tracks` row, in the form the database returns it (dates
/// through [storedDateTime]), so it can be compared with a stored row by `==`.
///
/// The scan read the file's ReplayGain tags for every track it gives
/// (WI-042), so the row says so (`replayGainRead`): a stored row from
/// before schema v6 differs and is written again.
TrackRow trackRowFor(Track track) => TrackRow(
  id: track.id.value,
  uri: track.uri,
  title: track.title,
  artist: track.artist,
  artistId: track.artistId.value,
  album: track.album,
  albumId: track.albumId.value,
  albumArtist: track.albumArtist,
  genre: track.genre,
  trackNumber: track.trackNumber,
  discNumber: track.discNumber,
  year: track.year,
  durationMs: track.duration.inMilliseconds,
  folderPath: track.folderPath,
  fileName: track.fileName,
  mimeType: track.mimeType,
  sizeBytes: track.sizeBytes,
  bitrate: track.bitrate,
  sampleRate: track.sampleRate,
  bitsPerSample: track.bitsPerSample,
  dateAdded: storedDateTime(track.dateAdded),
  dateModified: storedDateTime(track.dateModified),
  artworkPath: track.artworkPath,
  replayGainTrackDb: track.replayGain.trackGainDb,
  replayGainTrackPeak: track.replayGain.trackPeak,
  replayGainAlbumDb: track.replayGain.albumGainDb,
  replayGainAlbumPeak: track.replayGain.albumPeak,
  replayGainRead: true,
);

/// The albums, artists, genres and folders a set of tracks makes up.
///
/// Derived from the tracks alone, so the same tracks always give the same
/// rows (ties are broken by a fixed track order).
final class LibraryCollections {
  LibraryCollections._(
    this.albums,
    this.artists,
    this.genres,
    this.folders,
    this.firstTracks,
  );

  /// The collections of [tracks].
  ///
  /// - Album: title and artist are the most common among its tracks (album
  ///   artist tag first, else track artist); its artist id is the most
  ///   common id among tracks by that artist, else among all its tracks; year
  ///   is the latest.
  /// - Artist: name is the most common for its id; album count is distinct
  ///   albums among its tracks.
  /// - Genre: every non-blank genre tag, as written.
  /// - Folder: every track folder, plus each enclosing folder (with 0 tracks
  ///   of its own) so the folder tree can be walked from the top.
  factory LibraryCollections.of(Iterable<TrackRow> tracks) {
    final ordered = tracks.toList()..sort(_trackOrder);

    final byAlbum = <String, List<TrackRow>>{};
    final byArtist = <String, List<TrackRow>>{};
    final genreCounts = <String, int>{};
    final folderCounts = <String, int>{};
    for (final track in ordered) {
      byAlbum.putIfAbsent(track.albumId, () => []).add(track);
      byArtist.putIfAbsent(track.artistId, () => []).add(track);
      final genre = track.genre;
      if (genre != null && genre.trim().isNotEmpty) {
        genreCounts[genre] = (genreCounts[genre] ?? 0) + 1;
      }
      final folder = track.folderPath;
      if (folder != null && folder.isNotEmpty) {
        folderCounts[folder] = (folderCounts[folder] ?? 0) + 1;
        for (
          var slash = folder.lastIndexOf('/');
          slash > 0;
          slash = folder.lastIndexOf('/', slash - 1)
        ) {
          folderCounts.putIfAbsent(folder.substring(0, slash), () => 0);
        }
      }
    }

    final albums = <String, AlbumRow>{
      for (final MapEntry(key: id, value: rows) in byAlbum.entries)
        id: _albumOf(id, rows),
    };
    final artists = <String, ArtistRow>{
      for (final MapEntry(key: id, value: rows) in byArtist.entries)
        id: ArtistRow(
          id: id,
          name: _mostCommon(rows.map((t) => t.artist))!,
          albumCount: rows.map((t) => t.albumId).toSet().length,
          trackCount: rows.length,
        ),
    };
    final genres = <String, GenreRow>{
      for (final MapEntry(key: name, value: count) in genreCounts.entries)
        name: GenreRow(name: name, trackCount: count),
    };
    final folders = <String, FolderRow>{
      for (final MapEntry(key: path, value: count) in folderCounts.entries)
        path: FolderRow(path: path, trackCount: count),
    };
    final firstTracks = <String, String>{
      for (final MapEntry(key: id, value: rows) in byAlbum.entries)
        id: rows.first.id,
    };
    return LibraryCollections._(albums, artists, genres, folders, firstTracks);
  }

  /// Keyed by album id.
  final Map<String, AlbumRow> albums;

  /// Keyed by artist id.
  final Map<String, ArtistRow> artists;

  /// Keyed by genre name.
  final Map<String, GenreRow> genres;

  /// Keyed by folder path.
  final Map<String, FolderRow> folders;

  /// The id of each album's first track (disc, track number, id), keyed by
  /// album id.
  final Map<String, String> firstTracks;
}

AlbumRow _albumOf(String id, List<TrackRow> rows) {
  final albumArtist = _mostCommon(
    rows.map((t) => t.albumArtist).where((a) => a != null && a.isNotEmpty),
  );
  final artist = albumArtist ?? _mostCommon(rows.map((t) => t.artist))!;
  final artistId =
      _mostCommon(
        rows.where((t) => t.artist == artist).map((t) => t.artistId),
      ) ??
      _mostCommon(rows.map((t) => t.artistId))!;
  final years = rows.map((t) => t.year).whereType<int>();
  return AlbumRow(
    id: id,
    title: _mostCommon(rows.map((t) => t.album))!,
    artist: artist,
    artistId: artistId,
    year: years.isEmpty ? null : years.reduce((a, b) => a > b ? a : b),
    trackCount: rows.length,
  );
}

// Disc, then track number (unnumbered last), then id: a fixed order, so ties
// in _mostCommon always resolve the same way.
int _trackOrder(TrackRow a, TrackRow b) {
  final disc = (a.discNumber ?? 1 << 30).compareTo(b.discNumber ?? 1 << 30);
  if (disc != 0) return disc;
  final number = (a.trackNumber ?? 1 << 30).compareTo(b.trackNumber ?? 1 << 30);
  if (number != 0) return number;
  return a.id.compareTo(b.id);
}

/// The value seen most often in [values]; on a tie, the one that reached
/// that count first. Null when [values] is empty.
T? _mostCommon<T>(Iterable<T> values) {
  final counts = <T, int>{};
  T? best;
  var bestCount = 0;
  for (final value in values) {
    final count = (counts[value] ?? 0) + 1;
    counts[value] = count;
    if (count > bestCount) {
      best = value;
      bestCount = count;
    }
  }
  return best;
}
