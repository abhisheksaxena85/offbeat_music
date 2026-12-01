import 'package:drift/drift.dart';

// Play history (WI-020). Track ids are `MediaId.value` text without a
// foreign key to `tracks` (see `library_tables.dart`). Dates are ISO-8601
// text.

/// One counted play (`PlayEvent`).
@DataClassName('PlayEventRow')
@TableIndex(name: 'play_events_played_at', columns: {#playedAt})
@TableIndex(name: 'play_events_track_id', columns: {#trackId})
class PlayEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get trackId => text()();
  DateTimeColumn get playedAt => dateTime()();

  /// `PlayEvent.listened` in milliseconds.
  IntColumn get listenedMs => integer()();

  /// Where the play's queue was started from (`PlaySource`, WI-055, schema
  /// v5): `album`, `artist`, `playlist` or `liked`; null for anything else
  /// and for plays recorded before v5.
  TextColumn get sourceKind => text().nullable()();

  /// The source's id: `MediaId.value` of an album or artist, a playlist id;
  /// null for Liked songs and for no source.
  TextColumn get sourceId => text().nullable()();
}
