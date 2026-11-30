import 'package:drift/drift.dart';

// Playlists, their entries and rules, and likes (WI-020). Track ids are
// `MediaId.value` text without a foreign key to `tracks` (see
// `library_tables.dart`). Dates are ISO-8601 text.

/// One playlist made in the app (`Playlist`).
@DataClassName('PlaylistRow')
class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get coverPath => text().nullable()();
  BoolColumn get isSmart => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// One track at one place in a playlist (`PlaylistEntry`).
///
/// Positions are unique per playlist; the repository keeps them 0…n-1
/// without gaps. SQLite checks the unique index row by row, so a move that
/// shifts a range first parks the shifted positions out of range (negative)
/// and then writes the final ones.
@DataClassName('PlaylistEntryRow')
@TableIndex(
  name: 'playlist_entries_playlist_position',
  columns: {#playlistId, #position},
  unique: true,
)
@TableIndex(name: 'playlist_entries_track_id', columns: {#trackId})
class PlaylistEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  TextColumn get trackId => text()();
  IntColumn get position => integer()();
  DateTimeColumn get addedAt => dateTime()();
}

/// The rules of one smart playlist (`SmartPlaylistRule`).
@DataClassName('SmartPlaylistRuleRow')
class SmartPlaylistRules extends Table {
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();

  /// `SmartMatch.name`: `all` or `any`.
  TextColumn get match => text()();

  /// The conditions in display order, as a JSON array (the repository
  /// encodes and decodes `SmartCondition`).
  TextColumn get conditionsJson => text()();

  /// "Up to N songs"; null means no limit.
  IntColumn get songLimit => integer().nullable()();

  /// `SmartSort.name`.
  TextColumn get sort => text()();

  @override
  Set<Column<Object>> get primaryKey => {playlistId};
}

/// One liked track (`Like`).
@DataClassName('LikeRow')
@TableIndex(name: 'likes_liked_at', columns: {#likedAt})
class Likes extends Table {
  TextColumn get trackId => text()();
  DateTimeColumn get likedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {trackId};
}
