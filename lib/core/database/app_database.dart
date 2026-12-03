import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import 'tables/history_tables.dart';
import 'tables/library_tables.dart';
import 'tables/player_tables.dart';
import 'tables/playlist_tables.dart';

part 'app_database.g.dart';

/// The app's SQLite database (ADR-004).
///
/// Every schema change bumps [schemaVersion], adds a step to [migration],
/// a schema dump (`dart run drift_dev schema dump`) and a migration test
/// (`test/core/database/migration_test.dart`).
@DriftDatabase(
  tables: [
    Tracks,
    Albums,
    Artists,
    Genres,
    Folders,
    LibraryScanMarks,
    TagOverrides,
    LyricsCache,
    RecentSearches,
    Pins,
    Playlists,
    PlaylistEntries,
    SmartPlaylistRules,
    Likes,
    PlayEvents,
    EqPresets,
    SavedQueues,
    SavedQueueEntries,
    PlaybackSessions,
  ],
  include: {'search.drift'},
)
class AppDatabase extends _$AppDatabase {
  /// A database on [executor]; tests pass `NativeDatabase.memory()`.
  AppDatabase(super.executor);

  /// The database file in the app support folder, opened on a background
  /// isolate when first used.
  factory AppDatabase.openDefault() => AppDatabase(
    LazyDatabase(() async {
      final folder = await getApplicationSupportDirectory();
      return NativeDatabase.createInBackground(
        File('${folder.path}${Platform.pathSeparator}$fileName'),
      );
    }),
  );

  /// Marks the WAV tracks for one more read (v7, WI-057): until then the
  /// scan read no WAV tags, so their title, artist and album were the file
  /// name and folder. The same test as `isWavFile`.
  static const String wavTagsUnreadSql =
      'UPDATE tracks SET replay_gain_read = 0 WHERE '
      "lower(mime_type) IN ('audio/x-wav', 'audio/wav', 'audio/wave', "
      "'audio/vnd.wave') OR lower(file_name) LIKE '%.wav'";

  /// Name of the database file.
  static const String fileName = 'offbeat.sqlite';

  // v1: WI-020. v2: WI-022, `library_scan_marks`. v3: WI-023, `pins`.
  // v4: WI-025, `saved_queues`, `saved_queue_entries`, `playback_sessions`.
  // v5: WI-055, `source_kind` / `source_id` on `play_events` and
  // `playback_sessions` (where the queue was started from).
  // v6: WI-042, ReplayGain on `tracks` (`replay_gain_*`), and
  // `replay_gain_read` so the next scan reads the tags of tracks stored
  // before.
  // v7: WI-057, no schema change: the WAV tracks stored before get
  // `replay_gain_read` = 0, so the next scan reads their tags once
  // (ADR-015).
  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await migrator.createTable(libraryScanMarks);
      if (from < 3) await migrator.createTable(pins);
      if (from < 4) {
        await migrator.createTable(savedQueues);
        await migrator.createTable(savedQueueEntries);
        await migrator.createTable(playbackSessions);
      }
      if (from < 5) {
        await migrator.addColumn(playEvents, playEvents.sourceKind);
        await migrator.addColumn(playEvents, playEvents.sourceId);
        // From v3 or older, the v4 step has just created
        // `playback_sessions` from the current definition, with these
        // columns.
        if (from == 4) {
          await migrator.addColumn(
            playbackSessions,
            playbackSessions.sourceKind,
          );
          await migrator.addColumn(playbackSessions, playbackSessions.sourceId);
        }
      }
      if (from < 6) {
        await migrator.addColumn(tracks, tracks.replayGainTrackDb);
        await migrator.addColumn(tracks, tracks.replayGainTrackPeak);
        await migrator.addColumn(tracks, tracks.replayGainAlbumDb);
        await migrator.addColumn(tracks, tracks.replayGainAlbumPeak);
        await migrator.addColumn(tracks, tracks.replayGainRead);
        // The column's default (read) suits tracks the scan writes from now
        // on; the tracks stored before have not had their tags read.
        await customStatement('UPDATE tracks SET replay_gain_read = 0');
      }
      if (from < 7) {
        await customStatement(wavTagsUnreadSql);
      }
    },
    beforeOpen: (details) async {
      // SQLite leaves foreign keys off unless every connection turns them on;
      // playlist entries and rules rely on ON DELETE CASCADE.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
