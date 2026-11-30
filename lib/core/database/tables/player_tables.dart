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
