// Migration test harness (ADR-004: every schema change is a numbered drift
// migration with a test).
//
// When the schema changes:
//   1. bump `AppDatabase.schemaVersion` and add the step to its migration;
//   2. dart run build_runner build -d
//   3. dart run drift_dev schema dump lib/core/database/app_database.dart test/core/database/schemas/
//   4. dart run drift_dev schema generate test/core/database/schemas/ test/core/database/generated/
// The tests below then cover the new version: a fresh install, and an
// upgrade from every older version.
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

    expect(db.schemaVersion, 4);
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

    await verifier.migrateAndValidate(db, 2);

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

    await verifier.migrateAndValidate(db, 3);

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

    await verifier.migrateAndValidate(db, 4);

    expect((await db.select(db.playlists).get()).map((p) => p.name), [
      'Night drive',
    ]);
    expect(await db.select(db.savedQueues).get(), isEmpty);
    expect(await db.select(db.savedQueueEntries).get(), isEmpty);
    expect(await db.select(db.playbackSessions).get(), isEmpty);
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
