// Equalizer presets CRUD (AC1) on an in-memory database.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/player/data/drift_eq_preset_repository.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';

void main() {
  late AppDatabase db;
  late DriftEqPresetRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftEqPresetRepository(db);
  });

  tearDown(() => db.close());

  final custom = EqPreset(
    id: 'my-car',
    name: 'My car',
    gainsDb: const [3.5, 2, 0, -1.25, 0, 1.5, 12],
  );

  test('create, then read one and all', () async {
    await repository.save(custom);
    for (final preset in EqPreset.builtIns) {
      await repository.save(preset);
    }

    expect(await repository.byId('my-car'), custom);
    expect(await repository.byId('warm'), EqPreset.builtIns[1]);
    expect(await repository.byId('missing'), isNull);
    expect(
      await repository.all(),
      unorderedEquals([custom, ...EqPreset.builtIns]),
    );
  });

  test('gains keep their exact values, negative and fractional', () async {
    final edge = EqPreset(
      id: 'edge',
      name: 'Edge',
      gainsDb: const [-12, 12, 0.1, -0.1, 1 / 3, -11.999, 0],
    );
    await repository.save(edge);
    expect((await repository.byId('edge'))!.gainsDb, edge.gainsDb);
  });

  test('update replaces name, gains and flag', () async {
    await repository.save(custom);
    final updated = EqPreset(
      id: 'my-car',
      name: 'Car (night)',
      gainsDb: const [0, 0, 0, 0, 0, 0, 0],
      isBuiltIn: true,
    );

    await repository.save(updated);

    expect(await repository.byId('my-car'), updated);
    expect(await repository.all(), hasLength(1));
  });

  test('delete removes the preset and reports whether it existed', () async {
    await repository.save(custom);

    expect(await repository.delete('my-car'), isTrue);
    expect(await repository.byId('my-car'), isNull);
    expect(await repository.delete('my-car'), isFalse);
  });
}
