import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';

import '../../value_equality.dart';

void main() {
  EqPreset preset({
    String id = 'custom-1',
    String name = 'Late night',
    List<double> gainsDb = const [3, 2, 0, -1, 0, 1, 2],
    bool isBuiltIn = false,
  }) => EqPreset(id: id, name: name, gainsDb: gainsDb, isBuiltIn: isBuiltIn);

  group('EqPreset', () {
    test('value equality covers every field, gains by value', () {
      expectValueEquality(preset(), preset(gainsDb: [3, 2, 0, -1, 0, 1, 2]), {
        'id': preset(id: 'custom-2'),
        'name': preset(name: 'Early morning'),
        'gainsDb': preset(gainsDb: const [3, 2, 0, -1, 0, 1, 3]),
        'isBuiltIn': preset(isBuiltIn: true),
      });
    });

    test('seven bands, 60 Hz to 15 kHz, ±12 dB (S-50)', () {
      expect(EqPreset.bandCount, 7);
      expect(EqPreset.bandFrequenciesHz, hasLength(EqPreset.bandCount));
      expect(EqPreset.bandFrequenciesHz.first, 60);
      expect(EqPreset.bandFrequenciesHz.last, 15000);
      expect(EqPreset.maxGainDb, 12);
    });

    test('the five built-ins match gen/s_studio.js PRESETS', () {
      final byName = {for (final p in EqPreset.builtIns) p.name: p.gainsDb};
      expect(byName, {
        'Flat': [0, 0, 0, 0, 0, 0, 0],
        'Warm': [4, 4, 2, 0, -1, 0, 2],
        'Bass boost': [8, 6, 3, 0, 0, 0, 0],
        'Vocal': [-2, -1, 1, 4, 4, 2, -1],
        'Bright': [-1, -1, 0, 1, 3, 6, 7],
      });
      expect(EqPreset.builtIns.every((p) => p.isBuiltIn), isTrue);
      final ids = EqPreset.builtIns.map((p) => p.id).toSet();
      expect(ids, hasLength(5));
    });

    test('gains are copied and cannot be changed afterwards', () {
      final source = <double>[0, 0, 0, 0, 0, 0, 0];
      final p = preset(gainsDb: source);
      source[0] = 12;
      expect(p.gainsDb.first, 0);
      expect(() => p.gainsDb[0] = 1, throwsUnsupportedError);
      expect(() => EqPreset.builtIns.clear(), throwsUnsupportedError);
    });

    test('rejects a wrong band count, out-of-range gains and empty names', () {
      expect(() => preset(gainsDb: const [0, 0, 0]), throwsArgumentError);
      expect(
        () => preset(gainsDb: const [0, 0, 0, 0, 0, 0, 0, 0]),
        throwsArgumentError,
      );
      expect(
        () => preset(gainsDb: const [12.5, 0, 0, 0, 0, 0, 0]),
        throwsArgumentError,
      );
      expect(
        () => preset(gainsDb: const [0, 0, 0, double.nan, 0, 0, 0]),
        throwsArgumentError,
      );
      expect(() => preset(id: ''), throwsArgumentError);
      expect(() => preset(name: ''), throwsArgumentError);
      // The limits themselves are allowed.
      expect(preset(gainsDb: const [12, -12, 0, 0, 0, 0, 0]).gainsDb[1], -12);
    });
  });
}
