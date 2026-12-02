// WI-041: what the Equalizer (S-50) shows and how its controls change the
// settings, on the designed layout and on 5-band and 10-band devices.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/player/presentation/shared/equalizer_controller.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

EqBandMapping device(List<double> hz) => EqBandMapping(
  DeviceEqualizerInfo(
    bands: [for (final f in hz) DeviceEqBand(f)],
    minDb: -15,
    maxDb: 15,
  ),
);

final fiveBand = device([60, 230, 910, 3600, 14000]);
final tenBand = device([
  31.25, 62.5, 125, 250, 500, 1000, 2000, 4000, 8000, 16000, //
]);

EqPreset preset(String id) => EqPreset.builtIns.firstWhere((p) => p.id == id);

EqSettings on(String id) => EqSettings.preset(preset(id), enabled: true);

List<int?> gains(List<EqualizerSlot?> slots) => [
  for (final slot in slots) slot?.gainDb,
];

void main() {
  final l10n = AppLocalizationsEn();

  test('frequencies as the screen shows them', () {
    expect(eqFrequencyLabel(60), '60');
    expect(eqFrequencyLabel(230), '230');
    expect(eqFrequencyLabel(62.5), '63');
    expect(eqFrequencyLabel(999.6), '1k');
    expect(eqFrequencyLabel(1000), '1k');
    expect(eqFrequencyLabel(2400), '2.4k');
    expect(eqFrequencyLabel(3600), '3.6k');
    expect(eqFrequencyLabel(14000), '14k');
    expect(eqFrequencyLabel(15000), '15k');
  });

  group('slots', () {
    test('the designed layout: the artboard\'s labels and Warm', () {
      final slots = equalizerSlots(on('warm'), EqBandMapping.design);
      expect(
        [for (final s in slots) s!.label],
        [
          '60', '150', '400', '1k', '2.4k', '6k', '15k', //
        ],
      );
      expect(gains(slots), [4, 4, 2, 0, -1, 0, 2]);
    });

    test('5 bands: two empty slots, device frequencies, preset values', () {
      final slots = equalizerSlots(on('bass-boost'), fiveBand);
      expect(
        [for (final s in slots) s?.label],
        [
          '60', '230', null, '910', '3.6k', null, '14k', //
        ],
      );
      expect(gains(slots), [8, 5, null, 0, 0, null, 0]);
    });

    test('10 bands: shared slots show a range and the mean', () {
      final slots = equalizerSlots(on('bass-boost'), tenBand);
      expect(
        [for (final s in slots) s!.label],
        [
          '31–63', '125', '250–500', '1k', '2k', '4k–8k', '16k', //
        ],
      );
      // (8 + 7.91) / 2, 6.4, (4.44 + 2.27) / 2, 0…
      expect(gains(slots), [8, 6, 3, 0, 0, 0, 0]);
    });
  });

  group('editing', () {
    test('a slot moved: no preset, on, other bands play as before', () {
      final warm = EqSettings.preset(preset('warm'), enabled: false);
      final before = fiveBand.playedGains(warm.gainsDb, preset: true);
      final edited = eqWithSlot(warm, fiveBand, 3, 6);
      expect(edited.presetId, isNull);
      expect(edited.enabled, isTrue);
      final after = fiveBand.playedGains(edited.gainsDb, preset: false);
      for (final band in [0, 1, 3, 4]) {
        expect(after[band], closeTo(before[band], 1e-9), reason: '$band');
      }
      expect(after[2], 6);
      expect(gains(equalizerSlots(edited, fiveBand))[3], 6);
    });

    test('on 10 bands a slot moves all its bands', () {
      final edited = eqWithSlot(on('flat'), tenBand, 5, -4);
      expect(tenBand.playedGains(edited.gainsDb, preset: false), [
        0, 0, 0, 0, 0, 0, 0, -4, -4, 0, //
      ]);
    });

    test('gains stay within ±12', () {
      final edited = eqWithSlot(on('flat'), EqBandMapping.design, 0, 20);
      expect(edited.gainsDb.first, 12);
    });

    test('preset, on / off, reset', () {
      expect(eqWithPreset(preset('vocal')), on('vocal'));
      final off = eqWithEnabled(on('warm'), false);
      expect(off.enabled, isFalse);
      expect(off.presetId, 'warm');
      expect(off.gainsDb, preset('warm').gainsDb);
      expect(eqReset(off), EqSettings.preset(preset('flat'), enabled: false));
      expect(eqReset(on('warm')), on('flat'));
    });
  });

  group('words', () {
    test('preset names, Custom', () {
      expect(eqPresetName('bass-boost', l10n), 'Bass boost');
      expect(eqPresetName('mine', l10n), isNull);
      expect(eqName(on('bright'), l10n), 'Bright');
      expect(eqName(eqWithSlot(on('flat'), fiveBand, 0, 3), l10n), 'Custom');
    });

    test('the summary line (gen/s_studio.js), and cuts only', () {
      String summary(EqSettings eq, EqBandMapping mapping) =>
          equalizerSummary(eq, equalizerSlots(eq, mapping), l10n);
      expect(summary(on('warm'), EqBandMapping.design), 'Warm: up to +4 dB');
      expect(summary(on('bass-boost'), fiveBand), 'Bass boost: up to +8 dB');
      expect(summary(on('flat'), fiveBand), 'Flat: no change to the sound');
      expect(
        summary(eqWithSlot(on('flat'), fiveBand, 1, -3), fiveBand),
        'Custom: cuts up to −3 dB',
      );
      expect(
        summary(eqWithEnabled(on('warm'), false), fiveBand),
        'Equalizer is off',
      );
    });

    test('gains as read out', () {
      expect(eqGainText(4), '+4');
      expect(eqGainText(0), '0');
      expect(eqGainText(-2), '-2');
    });
  });
}
