// WI-041 AC1: the designed seven-slot layout on 5-band and 10-band devices,
// and the five presets (`gen/s_studio.js` `PRESETS`) at the device's band
// frequencies. Expected gains were computed apart from the app's code
// (log-frequency interpolation between 60, 150, 400, 1k, 2.4k, 6k, 15k Hz).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';

/// Android's stock 5-band equalizer.
final fiveBand = DeviceEqualizerInfo(
  bands: [
    for (final hz in [60, 230, 910, 3600, 14000]) DeviceEqBand(hz * 1.0),
  ],
  minDb: -15,
  maxDb: 15,
);

/// A 10-band (octave) equalizer.
final tenBand = DeviceEqualizerInfo(
  bands: [
    for (final hz in [
      31.25,
      62.5,
      125,
      250,
      500,
      1000,
      2000,
      4000,
      8000,
      16000,
    ])
      DeviceEqBand(hz.toDouble()),
  ],
  minDb: -15,
  maxDb: 15,
);

EqPreset preset(String id) => EqPreset.builtIns.firstWhere((p) => p.id == id);

/// Matches a list of gains, each within 0.01 dB of [expected].
Matcher gainsNear(List<num> expected) => predicate<List<double>>(
  (actual) =>
      actual.length == expected.length &&
      [
        for (var i = 0; i < actual.length; i++)
          (actual[i] - expected[i]).abs() <= 0.01,
      ].every((ok) => ok),
  'gains within 0.01 dB of $expected',
);

void main() {
  group('5-band device (60, 230, 910, 3.6k, 14k Hz)', () {
    final mapping = EqBandMapping(fiveBand);

    test('each band gets a slot of its own, nearest in pitch', () {
      expect(mapping.slotOfBand, [0, 1, 3, 4, 6]);
      expect(mapping.bandsInSlot, [
        [0],
        [1],
        <int>[],
        [2],
        [3],
        <int>[],
        [4],
      ]);
    });

    test('presets at the device frequencies', () {
      expect(mapping.presetGains(preset('flat')), [0, 0, 0, 0, 0]);
      expect(
        mapping.presetGains(preset('warm')),
        gainsNear([4, 3.13, 0.21, -0.56, 1.85]),
      );
      expect(
        mapping.presetGains(preset('bass-boost')),
        gainsNear([8, 4.69, 0.31, 0, 0]),
      );
      expect(
        mapping.presetGains(preset('vocal')),
        gainsNear([-2, -0.13, 3.69, 3.11, -0.77]),
      );
      expect(
        mapping.presetGains(preset('bright')),
        gainsNear([-1, -0.56, 0.9, 4.33, 6.92]),
      );
    });
  });

  group('10-band device (31 Hz to 16 kHz, octaves)', () {
    final mapping = EqBandMapping(tenBand);

    test('each band sits in its nearest slot; slots hold several', () {
      expect(mapping.slotOfBand, [0, 0, 1, 2, 2, 3, 4, 5, 5, 6]);
      expect(mapping.bandsInSlot, [
        [0, 1],
        [2],
        [3, 4],
        [5],
        [6],
        [7, 8],
        [9],
      ]);
    });

    test(
      'presets at the device frequencies (flat beyond 60 Hz and 15 kHz)',
      () {
        expect(mapping.presetGains(preset('flat')), List.filled(10, 0.0));
        expect(
          mapping.presetGains(preset('warm')),
          gainsNear([4, 4, 4, 2.96, 1.51, 0, -0.79, -0.44, 0.63, 2]),
        );
        expect(
          mapping.presetGains(preset('bass-boost')),
          gainsNear([8, 7.91, 6.4, 4.44, 2.27, 0, 0, 0, 0, 0]),
        );
        expect(
          mapping.presetGains(preset('vocal')),
          gainsNear([-2, -1.96, -1.2, 0.04, 1.73, 4, 4, 2.89, 1.06, -1]),
        );
        expect(
          mapping.presetGains(preset('bright')),
          gainsNear([-1, -1, -1, -0.48, 0.24, 1, 2.58, 4.67, 6.31, 7]),
        );
      },
    );
  });

  test('a device band at a slot frequency plays that slot exactly', () {
    final exact = EqBandMapping(
      DeviceEqualizerInfo(
        bands: [
          for (final hz in EqPreset.bandFrequenciesHz) DeviceEqBand(hz * 1.0),
        ],
        minDb: -15,
        maxDb: 15,
      ),
    );
    expect(exact.slotOfBand, [0, 1, 2, 3, 4, 5, 6]);
    for (final p in EqPreset.builtIns) {
      expect(exact.presetGains(p), gainsNear(p.gainsDb));
    }
  });

  test('gains stay within the device range and ±12 dB', () {
    final narrow = EqBandMapping(
      DeviceEqualizerInfo(
        bands: [DeviceEqBand(60), DeviceEqBand(1000), DeviceEqBand(15000)],
        minDb: -6,
        maxDb: 6,
      ),
    );
    expect(narrow.presetGains(preset('bass-boost')), [6, 0, 0]);
    expect(narrow.presetGains(preset('bright')), [-1, 1, 6]);

    final wide = EqBandMapping(
      DeviceEqualizerInfo(bands: [DeviceEqBand(60)], minDb: -20, maxDb: 20),
    );
    expect(wide.deviceGains([12, 0, 0, 0, 0, 0, 0]), [12]);
  });

  test(
    'bands crowded near one slot still get slots of their own, in order',
    () {
      final crowded = EqBandMapping(
        DeviceEqualizerInfo(
          bands: [DeviceEqBand(100), DeviceEqBand(120), DeviceEqBand(140)],
          minDb: -15,
          maxDb: 15,
        ),
      );
      final slots = crowded.slotOfBand;
      expect(slots.toSet(), hasLength(3));
      expect(slots, orderedEquals([...slots]..sort()));
      expect(slots, [0, 1, 2]);
    },
  );

  test('a custom curve is read between slots on a log-frequency axis', () {
    const curve = <double>[0, 0, 0, 12, 0, 0, 0];
    // Half-way in pitch between 400 Hz and 1 kHz: sqrt(400 * 1000).
    expect(EqBandMapping.curveAt(curve, 632.4555), closeTo(6, 1e-6));
    expect(EqBandMapping.curveAt(curve, 1000), 12);
    expect(EqBandMapping.curveAt(curve, 20), 0);
    expect(() => EqBandMapping.curveAt([0, 0], 60), throwsArgumentError);
  });

  test('device info is checked', () {
    expect(() => DeviceEqBand(0), throwsArgumentError);
    expect(
      () => DeviceEqualizerInfo(bands: const [], minDb: -15, maxDb: 15),
      throwsArgumentError,
    );
    expect(
      () => DeviceEqualizerInfo(
        bands: [DeviceEqBand(200), DeviceEqBand(100)],
        minDb: -15,
        maxDb: 15,
      ),
      throwsArgumentError,
    );
    expect(
      () => DeviceEqualizerInfo(bands: [DeviceEqBand(60)], minDb: 0, maxDb: 15),
      throwsArgumentError,
    );
    expect(
      fiveBand,
      DeviceEqualizerInfo(
        bands: [
          for (final hz in [60, 230, 910, 3600, 14000]) DeviceEqBand(hz * 1.0),
        ],
        minDb: -15,
        maxDb: 15,
      ),
    );
  });

  group('a curve set by hand (WI-041)', () {
    test('plays each slot\'s value on its device bands', () {
      const curve = <double>[1, 2, 3, 4, 5, 6, 7];
      expect(EqBandMapping(fiveBand).directGains(curve), [1, 2, 4, 5, 7]);
      expect(EqBandMapping(tenBand).directGains(curve), [
        1,
        1,
        2,
        3,
        3,
        4,
        5,
        6,
        6,
        7,
      ]);
      expect(EqBandMapping(fiveBand).playedGains(curve, preset: false), [
        1,
        2,
        4,
        5,
        7,
      ]);
      expect(
        EqBandMapping(fiveBand).playedGains(curve, preset: true),
        EqBandMapping(fiveBand).deviceGains(curve),
      );
    });

    test('curveFor gives back what the device bands play', () {
      final five = EqBandMapping(fiveBand);
      const gains = <double>[6, -3, 2, 0, 9];
      final curve = five.curveFor(gains);
      expect(five.directGains(curve), gains);
      // Empty slots (400 Hz, 6 kHz) on the line between the slots beside
      // them (150 Hz and 1 kHz; 2.4 and 15 kHz), by pitch.
      expect(curve[2], closeTo(-0.415, 0.01));
      expect(curve[5], closeTo(4.5, 0.01));

      final ten = EqBandMapping(tenBand);
      final tenCurve = ten.curveFor([4, 2, 0, 0, 0, 0, 0, 0, 0, 0]);
      expect(tenCurve.first, 3, reason: 'the mean of 31 and 63 Hz');
      expect(() => five.curveFor(const [0, 0]), throwsArgumentError);
    });

    test('within the device range', () {
      final narrow = EqBandMapping(
        DeviceEqualizerInfo(bands: [DeviceEqBand(60)], minDb: -6, maxDb: 6),
      );
      expect(narrow.directGains(const [12, 0, 0, 0, 0, 0, 0]), [6]);
    });
  });

  test('the design mapping: one band per slot, at the slot frequencies', () {
    final design = EqBandMapping.design;
    expect(design.slotOfBand, [0, 1, 2, 3, 4, 5, 6]);
    for (final p in EqPreset.builtIns) {
      expect(design.playedGains(p.gainsDb, preset: true), p.gainsDb);
      expect(design.curveFor(p.gainsDb), p.gainsDb);
    }
  });
}
