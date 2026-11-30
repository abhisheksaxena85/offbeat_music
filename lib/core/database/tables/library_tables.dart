import 'package:drift/drift.dart';

// Library index (WI-020): filled from the music source by the scanner
// (WI-022) and read by the library repositories. Media ids are stored in
// their text form `<prefix>:<sourceId>` (`MediaId.value`); the repositories
// convert rows to domain models (ADR-004), so this file has no domain types.
//
// Rows that point at a track (tag overrides, lyrics, likes, playlist entries,
// history) carry no foreign key to `tracks`: a track can drop out of a scan
// (card removed, file moved back later) and must not take the user's data
// with it.
//
// Dates: ISO-8601 text (`build.yaml`, `store_date_time_values_as_text`).

/// One track (`Track`).
@DataClassName('TrackRow')
@TableIndex(name: 'tracks_album_id', columns: {#albumId})
@TableIndex(name: 'tracks_artist_id', columns: {#artistId})
@TableIndex(name: 'tracks_genre', columns: {#genre})
@TableIndex(name: 'tracks_folder_path', columns: {#folderPath})
@TableIndex(name: 'tracks_date_added', columns: {#dateAdded})
class Tracks extends Table {
  TextColumn get id => text()();
  TextColumn get uri => text()();
  TextColumn get title => text()();
  TextColumn get artist => text()();
  TextColumn get artistId => text()();
  TextColumn get album => text()();
  TextColumn get albumId => text()();
  TextColumn get albumArtist => text().nullable()();
  TextColumn get genre => text().nullable()();
  IntColumn get trackNumber => integer().nullable()();
  IntColumn get discNumber => integer().nullable()();
  IntColumn get year => integer().nullable()();

  /// `Track.duration` in milliseconds.
  IntColumn get durationMs => integer()();
  TextColumn get folderPath => text().nullable()();
  TextColumn get fileName => text().nullable()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  IntColumn get bitrate => integer().nullable()();
  IntColumn get sampleRate => integer().nullable()();
  IntColumn get bitsPerSample => integer().nullable()();
  DateTimeColumn get dateAdded => dateTime()();
  DateTimeColumn get dateModified => dateTime()();
  TextColumn get artworkPath => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One album (`Album`).
@DataClassName('AlbumRow')
@TableIndex(name: 'albums_artist_id', columns: {#artistId})
class Albums extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get artist => text()();
  TextColumn get artistId => text()();
  IntColumn get year => integer().nullable()();
  IntColumn get trackCount => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One artist (`Artist`).
@DataClassName('ArtistRow')
class Artists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get albumCount => integer()();
  IntColumn get trackCount => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One genre, keyed by its tag name (`Genre`).
@DataClassName('GenreRow')
class Genres extends Table {
  TextColumn get name => text()();
  IntColumn get trackCount => integer()();

  @override
  Set<Column<Object>> get primaryKey => {name};
}

/// One folder, keyed by its normalised relative path (`Folder`).
@DataClassName('FolderRow')
class Folders extends Table {
  TextColumn get path => text()();
  IntColumn get trackCount => integer()();

  @override
  Set<Column<Object>> get primaryKey => {path};
}

/// MediaStore's change counter for one storage volume, as read when the last
/// completed scan started (WI-022, schema v2). A rescan reads only the items
/// changed since (`GENERATION_MODIFIED` above [generation], Android 11+),
/// besides items whose `DATE_MODIFIED` differs from the stored track's.
@DataClassName('LibraryScanMarkRow')
class LibraryScanMarks extends Table {
  /// MediaStore volume name, e.g. `external_primary`.
  TextColumn get volume => text()();

  /// `MediaStore.getVersion` of the volume: generations compare only within
  /// one version.
  TextColumn get version => text()();

  /// `MediaStore.getGeneration` of the volume.
  IntColumn get generation => integer()();

  @override
  Set<Column<Object>> get primaryKey => {volume};
}

/// Tag edits for one track (`TagOverride`); a null column keeps the file's
/// tag.
@DataClassName('TagOverrideRow')
class TagOverrides extends Table {
  TextColumn get trackId => text()();
  TextColumn get title => text().nullable()();
  TextColumn get artist => text().nullable()();
  TextColumn get album => text().nullable()();
  IntColumn get year => integer().nullable()();
  IntColumn get trackNumber => integer().nullable()();
  TextColumn get artworkPath => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {trackId};
}

/// Lyrics read from one track's file (`LyricsCacheEntry`).
@DataClassName('LyricsCacheRow')
class LyricsCache extends Table {
  TextColumn get trackId => text()();

  /// `LyricsKind.name`: `none`, `plain` or `synced`.
  TextColumn get kind => text()();

  /// Plain text or LRC source; empty for `none`.
  TextColumn get lyricsText => text()();
  DateTimeColumn get trackModifiedAt => dateTime()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {trackId};
}

/// One recent search (`RecentSearch`), unique by query text.
@DataClassName('RecentSearchRow')
@TableIndex(name: 'recent_searches_searched_at', columns: {#searchedAt})
class RecentSearches extends Table {
  TextColumn get query => text()();
  DateTimeColumn get searchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {query};
}
