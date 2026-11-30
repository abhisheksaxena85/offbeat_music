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

    expect(db.schemaVersion, 1);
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
