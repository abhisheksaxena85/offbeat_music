import 'eq_preset.dart';

/// Stores equalizer presets (S-50; ADR-004). The built-ins in
/// `EqPreset.builtIns` are not stored until WI-041 decides to seed them.
abstract interface class EqPresetRepository {
  /// Adds [preset], or replaces the stored preset with the same id.
  Future<void> save(EqPreset preset);

  /// The preset with [id], or null when there is none.
  Future<EqPreset?> byId(String id);

  /// Every stored preset, in no particular order.
  Future<List<EqPreset>> all();

  /// Removes the preset with [id]. Returns false when there was none.
  Future<bool> delete(String id);
}
