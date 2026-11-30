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
}
