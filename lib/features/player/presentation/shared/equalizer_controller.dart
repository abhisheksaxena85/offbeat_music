import '../../../../l10n/app_localizations.dart';
import '../../../settings/domain/eq_settings.dart';
import '../../domain/eq_band_mapping.dart';
import '../../domain/eq_preset.dart';

// What the Equalizer (S-50, WI-041) shows and how its controls change the
// settings, kept apart from the widgets. Pure functions on [EqSettings]
// and the device's [EqBandMapping].

/// One slot of the seven-slot layout that holds device bands: its label
/// (the device's frequency, "230", "3.6k"; "31–63" for several bands) and
/// the gain it plays, in whole decibels as the slider shows it.
final class EqualizerSlot {
  const EqualizerSlot({required this.label, required this.gainDb});

  final String label;
  final int gainDb;

  @override
  bool operator ==(Object other) =>
      other is EqualizerSlot && other.label == label && other.gainDb == gainDb;

  @override
  int get hashCode => Object.hash(label, gainDb);

  @override
  String toString() => 'EqualizerSlot($label, $gainDb dB)';
}

/// A frequency as the screen shows it: whole hertz below 1 kHz ("60",
/// "230"), else kilohertz with at most one decimal ("1k", "3.6k", "14k").
String eqFrequencyLabel(double hz) {
  if (hz.round() < 1000) return '${hz.round()}';
  final k = (hz / 100).round() / 10;
  final text = k == k.roundToDouble()
      ? k.toStringAsFixed(0)
      : k.toStringAsFixed(1);
  return '${text}k';
}

/// The seven slots for [eq] on the device of [mapping]: null for a slot
/// holding no device band, else its label and the gain it plays (the mean
/// when it holds several bands, rounded to whole decibels).
List<EqualizerSlot?> equalizerSlots(EqSettings eq, EqBandMapping mapping) {
  final played = mapping.playedGains(eq.gainsDb, preset: eq.presetId != null);
  return [
    for (final bands in mapping.bandsInSlot)
      if (bands.isEmpty)
        null
      else
        EqualizerSlot(
          label: _slotLabel(mapping, bands),
          gainDb:
              (bands.map((band) => played[band]).reduce((a, b) => a + b) /
                      bands.length)
                  .round(),
        ),
  ];
}

String _slotLabel(EqBandMapping mapping, List<int> bands) {
  final first = eqFrequencyLabel(mapping.device.bands[bands.first].centerHz);
  if (bands.length == 1) return first;
  return '$first–${eqFrequencyLabel(mapping.device.bands[bands.last].centerHz)}';
}

/// [eq] with the bands of [slot] set to [gainDb] (whole decibels within
/// ±12) and every other band playing as it did: a curve set by hand
/// ([EqBandMapping.curveFor]), no preset, turned on.
EqSettings eqWithSlot(
  EqSettings eq,
  EqBandMapping mapping,
  int slot,
  int gainDb,
) {
  final gain = gainDb.clamp(-EqPreset.maxGainDb, EqPreset.maxGainDb).toDouble();
  final played = [
    ...mapping.playedGains(eq.gainsDb, preset: eq.presetId != null),
  ];
  for (final band in mapping.bandsInSlot[slot]) {
    played[band] = gain;
  }
  return EqSettings(
    enabled: true,
    presetId: null,
    gainsDb: mapping.curveFor(played),
  );
}

/// [preset] picked: its curve, turned on (`gen/s_studio.js`: picking a
/// preset turns the equalizer on).
EqSettings eqWithPreset(EqPreset preset) =>
    EqSettings.preset(preset, enabled: true);

/// [eq] turned on or off; the curve stays.
EqSettings eqWithEnabled(EqSettings eq, bool enabled) =>
    EqSettings(enabled: enabled, presetId: eq.presetId, gainsDb: eq.gainsDb);

/// "Reset to flat": the Flat preset, on or off as [eq] was.
EqSettings eqReset(EqSettings eq) => EqSettings.preset(
  EqPreset.builtIns.firstWhere((preset) => preset.id == 'flat'),
  enabled: eq.enabled,
);

/// The name a built-in preset is shown by; null for any other id.
String? eqPresetName(String? presetId, AppLocalizations l10n) =>
    switch (presetId) {
      'flat' => l10n.equalizerPresetFlat,
      'warm' => l10n.equalizerPresetWarm,
      'bass-boost' => l10n.equalizerPresetBassBoost,
      'vocal' => l10n.equalizerPresetVocal,
      'bright' => l10n.equalizerPresetBright,
      _ => null,
    };

/// The curve's name: its preset's, else "Custom".
String eqName(EqSettings eq, AppLocalizations l10n) =>
    eqPresetName(eq.presetId, l10n) ?? l10n.equalizerCustom;

/// The line under the bands (`gen/s_studio.js`): "Equalizer is off"; else
/// "Warm: up to +4 dB", "Flat: no change to the sound", or, for a curve
/// that only cuts, "Custom: cuts up to −3 dB". Read from the [slots] the
/// screen shows.
String equalizerSummary(
  EqSettings eq,
  List<EqualizerSlot?> slots,
  AppLocalizations l10n,
) {
  if (!eq.enabled) return l10n.equalizerSummaryOff;
  final name = eqName(eq, l10n);
  final gains = [
    for (final slot in slots)
      if (slot != null) slot.gainDb,
  ];
  final peak = gains.fold(0, (a, b) => a > b ? a : b);
  final dip = gains.fold(0, (a, b) => a < b ? a : b);
  if (peak > 0) return l10n.equalizerSummaryUpTo(name, peak);
  if (dip < 0) return l10n.equalizerSummaryCuts(name, -dip);
  return l10n.equalizerSummaryFlat(name);
}

/// A gain as a screen reader says it: "+4", "0", "-2".
String eqGainText(int gainDb) => gainDb > 0 ? '+$gainDb' : '$gainDb';
