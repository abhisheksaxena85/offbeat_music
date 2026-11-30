/// An equalizer curve on the seven designed bands (S-50: 60 Hz to 15 kHz,
/// ±12 dB). WI-041 maps it onto the device's own bands.
final class EqPreset {
  /// Throws [ArgumentError] unless [gainsDb] has [bandCount] values within
  /// ±[maxGainDb].
  EqPreset({
    required this.id,
    required this.name,
    required List<double> gainsDb,
    this.isBuiltIn = false,
  }) : gainsDb = List.unmodifiable(gainsDb) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id', 'Must not be empty');
    if (name.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must not be empty');
    }
    if (gainsDb.length != bandCount) {
      throw ArgumentError.value(
        gainsDb,
        'gainsDb',
        'Needs $bandCount values, one per band',
      );
    }
    for (final gain in gainsDb) {
      if (!gain.isFinite || gain.abs() > maxGainDb) {
        throw ArgumentError.value(
          gainsDb,
          'gainsDb',
          'Each value must be within ±$maxGainDb dB',
        );
      }
    }
  }

  /// Number of bands in the designed layout.
  static const int bandCount = 7;

  /// Largest boost or cut, in decibels.
  static const double maxGainDb = 12;

  /// Centre frequency of each band, in hertz (`gen/s_studio.js` `BANDS`).
  static const List<int> bandFrequenciesHz = [
    60,
    150,
    400,
    1000,
    2400,
    6000,
    15000,
  ];

  /// The five presets of S-50, as drawn in `gen/s_studio.js` `PRESETS`.
  static final List<EqPreset> builtIns = List.unmodifiable([
    EqPreset(
      id: 'flat',
      name: 'Flat',
      gainsDb: const [0, 0, 0, 0, 0, 0, 0],
      isBuiltIn: true,
    ),
    EqPreset(
      id: 'warm',
      name: 'Warm',
      gainsDb: const [4, 4, 2, 0, -1, 0, 2],
      isBuiltIn: true,
    ),
    EqPreset(
      id: 'bass-boost',
      name: 'Bass boost',
      gainsDb: const [8, 6, 3, 0, 0, 0, 0],
      isBuiltIn: true,
    ),
    EqPreset(
      id: 'vocal',
      name: 'Vocal',
      gainsDb: const [-2, -1, 1, 4, 4, 2, -1],
      isBuiltIn: true,
    ),
    EqPreset(
      id: 'bright',
      name: 'Bright',
      gainsDb: const [-1, -1, 0, 1, 3, 6, 7],
      isBuiltIn: true,
    ),
  ]);

  /// Stable key (built-ins use fixed ids such as `flat`).
  final String id;

  /// Display name. Built-in names are replaced by localised strings in the
  /// UI (WI-041).
  final String name;

  /// Gain per band in decibels, low to high; unmodifiable.
  final List<double> gainsDb;
  final bool isBuiltIn;

  @override
  bool operator ==(Object other) =>
      other is EqPreset &&
      other.id == id &&
      other.name == name &&
      other.isBuiltIn == isBuiltIn &&
      _listEquals(other.gainsDb, gainsDb);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(gainsDb), isBuiltIn);

  @override
  String toString() => 'EqPreset($id, $gainsDb)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
