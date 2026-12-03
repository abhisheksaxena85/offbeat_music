// Migration test harness (ADR-004: every schema change is a numbered drift
// migration with a test).
//
// When the schema changes:
//   1. bump `AppDatabase.schemaVersion` and add the step to its migration;
//   2. dart run build_runner build -d
//   3. dart run drift_dev schema dump lib/core/database/app_database.dart test/core/database/schemas/
//   4. dart run drift_dev schema generate test/core/database/schemas/ test/core/database/generated/
// The tests below then cover the new version: a fresh install, and an
// upgrade from every older version. The data tests of each step migrate to
// the current version (the app always does) and validate against it: the
// verifier ignores tables a later version adds, not columns (WI-055).
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';

import 'generated/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('the current schema version has an exported schema', () {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.schemaVersion, 7);
    expect(GeneratedHelper.versions, contains(db.schemaVersion));
    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  test('a fresh database matches the exported schema of its version', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    // Opens an empty database (onCreate), then compares every table, column,
    // constraint and index with test/core/database/schemas/.
    await verifier.migrateAndValidate(db, db.schemaVersion);
    // And with what the generated code expects.
    await db.validateDatabaseSchema();
  });

  test('validation covers the search table, view and triggers', () async {
    for (final drop in [
      'DROP TRIGGER search_sync_override_update',
      'DROP VIEW search_source',
      'DROP TABLE track_search',
    ]) {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(drop);

      await expectLater(
        db.validateDatabaseSchema(),
        throwsA(anything),
        reason: drop,
      );
    }
  });

  test('upgrade from v1 keeps the library and adds empty scan marks', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute(
      "INSERT INTO tracks (id, uri, title, artist, artist_id, album, "
      "album_id, duration_ms, date_added, date_modified) VALUES ('ms:7', "
      "'content://media/external/audio/media/7', 'Low Tide', 'Mira Solanke', "
      "'ms:1', 'Harbour Lights', 'ms:10', 180000, "
      "'2026-06-01T08:00:00.000Z', '2026-06-01T08:00:00.000Z')",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);

    final tracks = await db.select(db.tracks).get();
    expect(tracks.map((t) => (t.id, t.title)), [('ms:7', 'Low Tide')]);
    expect(await db.select(db.libraryScanMarks).get(), isEmpty);
  });

  test('upgrade from v2 keeps likes and scan marks and adds no pins', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase.execute(
      "INSERT INTO likes (track_id, liked_at) VALUES "
      "('ms:7', '2026-06-01T08:00:00.000Z')",
    );
    schema.rawDatabase.execute(
      "INSERT INTO library_scan_marks (volume, version, generation) VALUES "
      "('external_primary', 'v1', 42)",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);

    expect((await db.select(db.likes).get()).map((l) => l.trackId), ['ms:7']);
    final marks = await db.select(db.libraryScanMarks).get();
    expect(marks.map((m) => (m.volume, m.generation)), [
      ('external_primary', 42),
    ]);
    expect(await db.select(db.pins).get(), isEmpty);
  });

  test('upgrade from v3 keeps pins and playlists and adds empty queue and '
      'session tables', () async {
    final schema = await verifier.schemaAt(3);
    schema.rawDatabase.execute(
      "INSERT INTO playlists (id, name, is_smart, created_at, updated_at) "
      "VALUES (1, 'Night drive', 0, '2026-06-01T08:00:00.000Z', "
      "'2026-06-01T08:00:00.000Z')",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);

    expect((await db.select(db.playlists).get()).map((p) => p.name), [
      'Night drive',
    ]);
    expect(await db.select(db.savedQueues).get(), isEmpty);
    expect(await db.select(db.savedQueueEntries).get(), isEmpty);
    expect(await db.select(db.playbackSessions).get(), isEmpty);
  });

  test('upgrade from v4 keeps plays and the session, with no source '
      '(WI-055)', () async {
    final schema = await verifier.schemaAt(4);
    for (final sql in [
      "INSERT INTO play_events (id, track_id, played_at, listened_ms) VALUES "
          "(1, 'ms:7', '2026-11-30T20:00:00.000Z', 31000), "
          "(2, 'ms:8', '2026-12-01T08:15:00.000Z', 95000)",
      'INSERT INTO playback_sessions (id, track_ids_json, play_order_json, '
          'current_index, position_ms, shuffle, repeat, saved_at) VALUES '
          "(0, '[\"ms:7\",\"ms:8\"]', '[1,0]', 1, 83000, 1, 'all', "
          "'2026-12-01T08:16:00.000Z')",
      "INSERT INTO saved_queues (id, name, created_at) VALUES "
          "(1, 'Sunday', '2026-11-29T10:00:00.000Z')",
      "INSERT INTO saved_queue_entries (queue_id, position, track_id) VALUES "
          "(1, 0, 'ms:8')",
    ]) {
      schema.rawDatabase.execute(sql);
    }
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);

    final plays = await (db.select(
      db.playEvents,
    )..orderBy([(e) => OrderingTerm.asc(e.id)])).get();
    expect(
      plays.map(
        (e) => (e.id, e.trackId, e.listenedMs, e.sourceKind, e.sourceId),
      ),
      [(1, 'ms:7', 31000, null, null), (2, 'ms:8', 95000, null, null)],
    );
    expect(plays.first.playedAt, DateTime.utc(2026, 11, 30, 20));
    final session = await db.select(db.playbackSessions).getSingle();
    expect(
      (
        session.trackIdsJson,
        session.playOrderJson,
        session.currentIndex,
        session.positionMs,
        session.shuffle,
        session.repeat,
        session.sourceKind,
        session.sourceId,
      ),
      ('["ms:7","ms:8"]', '[1,0]', 1, 83000, true, 'all', null, null),
    );
    expect(
      (await db.select(db.savedQueueEntries).get()).single.trackId,
      'ms:8',
    );

    // New rows take a source.
    await db
        .into(db.playEvents)
        .insert(
          PlayEventsCompanion.insert(
            trackId: 'ms:7',
            playedAt: DateTime.utc(2026, 12, 1, 9),
            listenedMs: 30000,
            sourceKind: const Value('playlist'),
            sourceId: const Value('3'),
          ),
        );
    final newest = await (db.select(
      db.playEvents,
    )..where((e) => e.id.equals(3))).getSingle();
    expect((newest.sourceKind, newest.sourceId), ('playlist', '3'));
  });

  test('upgrade from v5 keeps the tracks, with no gain and their tags not '
      'read yet (WI-042)', () async {
    final schema = await verifier.schemaAt(5);
    schema.rawDatabase.execute(
      "INSERT INTO tracks (id, uri, title, artist, artist_id, album, "
      "album_id, duration_ms, date_added, date_modified) VALUES ('ms:7', "
      "'content://media/external/audio/media/7', 'Low Tide', 'Mira Solanke', "
      "'ms:1', 'Harbour Lights', 'ms:10', 180000, "
      "'2026-06-01T08:00:00.000Z', '2026-06-01T08:00:00.000Z')",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);

    final old = await db.select(db.tracks).getSingle();
    expect(
      (
        old.title,
        old.replayGainTrackDb,
        old.replayGainTrackPeak,
        old.replayGainAlbumDb,
        old.replayGainAlbumPeak,
        old.replayGainRead,
      ),
      ('Low Tide', null, null, null, null, false),
    );

    // A track written from now on has had its tags read (the default).
    await db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            id: 'ms:8',
            uri: 'content://media/external/audio/media/8',
            title: 'Salt Road',
            artist: 'Mira Solanke',
            artistId: 'ms:1',
            album: 'Harbour Lights',
            albumId: 'ms:10',
            durationMs: 200000,
            dateAdded: DateTime.utc(2026, 12, 2),
            dateModified: DateTime.utc(2026, 12, 2),
            replayGainTrackDb: const Value(-6.5),
            replayGainTrackPeak: const Value(0.95),
          ),
        );
    final added = await (db.select(
      db.tracks,
    )..where((t) => t.id.equals('ms:8'))).getSingle();
    expect(
      (
        added.replayGainTrackDb,
        added.replayGainTrackPeak,
        added.replayGainRead,
      ),
      (-6.5, 0.95, true),
    );
  });

  test(
    'upgrade from v6 marks the WAV tracks for one more read (WI-057)',
    () async {
      final schema = await verifier.schemaAt(6);
      void insert(
        int id,
        String? mime,
        String? fileName,
      ) => schema.rawDatabase.execute(
        'INSERT INTO tracks (id, uri, title, artist, artist_id, album, '
        'album_id, duration_ms, date_added, date_modified, mime_type, '
        "file_name) VALUES ('ms:$id', 'content://media/external/audio/"
        "media/$id', 'take_$id', '', 'ms:99', 'Harbour Session', 'ms:70', "
        "1000, '2026-06-01T08:00:00.000Z', '2026-06-01T08:00:00.000Z', ?, ?)",
        [mime, fileName],
      );
      insert(1, 'audio/x-wav', 'take_1.wav');
      insert(2, 'audio/WAV', null);
      insert(3, null, 'TAKE_3.WAV');
      insert(4, 'audio/mpeg', 'take_4.mp3');
      insert(5, 'audio/flac', 'wav.flac');
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, db.schemaVersion);

      final read = {
        for (final row in await db.select(db.tracks).get())
          row.id: row.replayGainRead,
      };
      expect(read, {
        'ms:1': false,
        'ms:2': false,
        'ms:3': false,
        'ms:4': true,
        'ms:5': true,
      });
    },
  );

  test('a fresh v5 database stores a play with its source and a session '
      'with its source (WI-055)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement(
      'INSERT INTO play_events (track_id, played_at, listened_ms, '
      "source_kind, source_id) VALUES ('ms:7', '2026-12-01T08:00:00.000Z', "
      "30000, 'album', 'ms:104')",
    );
    await db.customStatement(
      'INSERT INTO playback_sessions (id, track_ids_json, position_ms, '
      "shuffle, repeat, saved_at, source_kind) VALUES (0, '[]', 0, 0, 'off', "
      "'2026-12-01T08:00:00.000Z', 'liked')",
    );
    final play = await db.select(db.playEvents).getSingle();
    expect((play.sourceKind, play.sourceId), ('album', 'ms:104'));
    final session = await db.select(db.playbackSessions).getSingle();
    expect((session.sourceKind, session.sourceId), ('liked', null));
  });

  test('the session table holds one row only (id 0)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Future<void> insert(int id) => db.customStatement(
      'INSERT INTO playback_sessions (id, track_ids_json, position_ms, '
      "shuffle, repeat, saved_at) VALUES ($id, '[]', 0, 0, 'off', "
      "'2026-12-01T08:00:00.000Z')",
    );
    await insert(0);
    await expectLater(insert(1), throwsA(anything));
  });

  // Equals AppDatabase.schemaVersion (checked by the first test).
  final target = GeneratedHelper.versions.last;
  for (final from in GeneratedHelper.versions.where((v) => v < target)) {
    test(
      'upgrade from v$from to v$target matches the exported schema',
      () async {
        final connection = await verifier.startAt(from);
        final db = AppDatabase(connection);
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, target);
      },
    );
  }
}
