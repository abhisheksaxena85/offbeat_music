import 'package:drift/drift.dart';

// Player data (WI-020).

/// One equalizer preset (`EqPreset`).
@DataClassName('EqPresetRow')
class EqPresets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// The seven band gains in dB, low to high, as a JSON array of numbers.
  TextColumn get gainsDbJson => text()();
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One saved queue (Studio Up Next "Save queue", WI-025, schema v4).
@DataClassName('SavedQueueRow')
class SavedQueues extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// One track at one place in a saved queue (in the order it played when
/// saved). A saved queue is written and deleted whole, never edited in
/// place, so the position is part of the key.
@DataClassName('SavedQueueEntryRow')
class SavedQueueEntries extends Table {
  IntColumn get queueId =>
      integer().references(SavedQueues, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();

  /// `MediaId.value`, without a foreign key to `tracks` (as playlists).
  TextColumn get trackId => text()();

  @override
  Set<Column<Object>> get primaryKey => {queueId, position};
}

/// The last playback session, restored at launch (WI-025, schema v4): one
/// row, id 0.
@DataClassName('PlaybackSessionRow')
class PlaybackSessions extends Table {
  IntColumn get id => integer()();

  /// The queue's track ids (`MediaId.value`) in queue order, as a JSON
  /// array.
  TextColumn get trackIdsJson => text()();

  /// Queue indices in play order as a JSON array, or null for queue order.
  TextColumn get playOrderJson => text().nullable()();

  /// The current item in the queue, or null when nothing was loaded.
  IntColumn get currentIndex => integer().nullable()();
  IntColumn get positionMs => integer()();
  BoolColumn get shuffle => boolean()();

  /// `RepeatMode.name`: `off`, `all` or `one`.
  TextColumn get repeat => text()();
  DateTimeColumn get savedAt => dateTime()();

  /// Where the queue was started from, as `play_events` stores it (WI-055,
  /// schema v5); both null for anything else and for sessions saved before
  /// v5.
  TextColumn get sourceKind => text().nullable()();
  TextColumn get sourceId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 0)'];
}
