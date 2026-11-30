import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/eq_preset.dart';
import '../domain/eq_preset_repository.dart';

/// [EqPresetRepository] on the `eq_presets` table; the band gains are stored
/// as a JSON array of numbers.
class DriftEqPresetRepository implements EqPresetRepository {
  DriftEqPresetRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(EqPreset preset) => _db
      .into(_db.eqPresets)
      .insertOnConflictUpdate(
        EqPresetsCompanion.insert(
          id: preset.id,
          name: preset.name,
          gainsDbJson: jsonEncode(preset.gainsDb),
          isBuiltIn: Value(preset.isBuiltIn),
        ),
      );

  @override
  Future<EqPreset?> byId(String id) async {
    final row = await (_db.select(
      _db.eqPresets,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<List<EqPreset>> all() async {
    final rows = await _db.select(_db.eqPresets).get();
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<bool> delete(String id) async {
    final removed = await (_db.delete(
      _db.eqPresets,
    )..where((p) => p.id.equals(id))).go();
    return removed > 0;
  }
}

EqPreset _fromRow(EqPresetRow row) => EqPreset(
  id: row.id,
  name: row.name,
  gainsDb: _decodeGains(jsonDecode(row.gainsDbJson)),
  isBuiltIn: row.isBuiltIn,
);

List<double> _decodeGains(Object? json) {
  if (json is List && json.every((gain) => gain is num)) {
    return [for (final gain in json) (gain as num).toDouble()];
  }
  throw FormatException('EQ gains must be a JSON array of numbers', json);
}
