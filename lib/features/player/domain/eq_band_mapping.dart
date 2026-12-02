// The device's equalizer and how the designed 7-band layout maps onto it
// (ADR-006, WI-041). Pure Dart.

import 'dart:math' as math;

import 'eq_preset.dart';

/// One band of the device's equalizer (Android `Equalizer`).
final class DeviceEqBand {
  /// Throws [ArgumentError] unless [centerHz] is a positive, finite number.
  DeviceEqBand(this.centerHz) {
    if (!centerHz.isFinite || centerHz <= 0) {
      throw ArgumentError.value(centerHz, 'centerHz', 'Must be above 0 Hz');
    }
  }

  /// Centre frequency in hertz.
  final double centerHz;

  @override
  bool operator ==(Object other) =>
      other is DeviceEqBand && other.centerHz == centerHz;

  @override
  int get hashCode => centerHz.hashCode;

  @override
  String toString() => 'DeviceEqBand($centerHz Hz)';
}

/// What the device's equalizer offers: its bands, low to high, and the gain
/// range each band takes. The device decides (often 5 bands, some 10).
final class DeviceEqualizerInfo {
  /// Throws [ArgumentError] unless there is at least one band, the bands
  /// rise in frequency, and [minDb] < 0 < [maxDb].
  DeviceEqualizerInfo({
    required List<DeviceEqBand> bands,
    required this.minDb,
    required this.maxDb,
  }) : bands = List.unmodifiable(bands) {
    if (bands.isEmpty) {
      throw ArgumentError.value(bands, 'bands', 'Needs at least one band');
    }
    for (var i = 1; i < bands.length; i++) {
      if (bands[i].centerHz <= bands[i - 1].centerHz) {
        throw ArgumentError.value(bands, 'bands', 'Must rise in frequency');
      }
    }
    if (!(minDb < 0 && maxDb > 0)) {
      throw ArgumentError('Gain range must include 0 dB: $minDb to $maxDb');
    }
  }

  /// The device's bands, low to high; unmodifiable.
  final List<DeviceEqBand> bands;

  /// Largest cut and boost the device takes, in decibels.
  final double minDb;
  final double maxDb;

  @override
  bool operator ==(Object other) =>
      other is DeviceEqualizerInfo &&
      other.minDb == minDb &&
      other.maxDb == maxDb &&
      _listEquals(other.bands, bands);

  @override
  int get hashCode => Object.hash(Object.hashAll(bands), minDb, maxDb);

  @override
  String toString() =>
      'DeviceEqualizerInfo(${bands.map((b) => b.centerHz).toList()}, '
      '$minDb to $maxDb dB)';
}

/// The device's equalizer as the handler drives it (ADR-006: Android's
/// `AndroidEqualizer` in the app, a fake in tests). Pure Dart: no plugin
/// types cross this interface.
abstract interface class DeviceEqualizer {
  /// The device's bands and gain range. Completes once the player has
  /// loaded audio for the first time (Android creates its equalizer with
  /// the audio session); it may fail when the device has no equalizer.
  Future<DeviceEqualizerInfo> get info;

  /// Turns the equalizer on or off. Off, the sound passes unchanged; the
  /// gains are kept.
  Future<void> setEnabled(bool enabled);

  /// Sets each band's gain in decibels: one value per band of [info], in
  /// its order, within its range.
  Future<void> setGains(List<double> gainsDb);
}

/// How the designed layout (S-50: seven slots, `EqPreset.bandFrequenciesHz`)
/// maps onto one device's bands (ADR-006, WI-041).
///
/// Each device band sits in one slot ([slotOfBand], [bandsInSlot]): with
/// up to seven bands each band gets a slot of its own, the one nearest in
/// pitch that keeps the bands in order (some slots stay empty); with more
/// than seven, each band goes to its nearest slot and a slot may hold
/// several.
///
/// What each device band plays ([playedGains]):
/// - A preset (`gen/s_studio.js` `PRESETS`) is a seven-slot curve read at
///   the device's own band frequencies ([deviceGains]): straight lines
///   between the slots on a log-frequency axis, flat beyond the first and
///   last slot. So the five presets sound alike on a 5-band and a 10-band
///   device.
/// - A curve set by hand sets each device band to its slot's value
///   ([directGains]), so a slider shows exactly what plays. [curveFor]
///   turns the device bands' gains back into such a curve.
///
/// Every gain stays within the device's range and ±`EqPreset.maxGainDb`.
final class EqBandMapping {
  EqBandMapping._(this.device, this.slotOfBand);

  /// The mapping for [device].
  factory EqBandMapping(DeviceEqualizerInfo device) {
    final pitches = [for (final band in device.bands) _pitch(band.centerHz)];
    final slots = pitches.length <= EqPreset.bandCount
        ? _ownSlots(pitches)
        : [for (final pitch in pitches) _nearestSlot(pitch)];
    return EqBandMapping._(device, List.unmodifiable(slots));
  }

  /// The designed layout itself (a band at each slot, ±12 dB): what the
  /// screen shows until the device's bands are known.
  static final EqBandMapping design = EqBandMapping(
    DeviceEqualizerInfo(
      bands: [
        for (final hz in EqPreset.bandFrequenciesHz) DeviceEqBand(hz * 1.0),
      ],
      minDb: -EqPreset.maxGainDb,
      maxDb: EqPreset.maxGainDb,
    ),
  );

  /// The device this mapping is for.
  final DeviceEqualizerInfo device;

  /// For each device band, in order, the slot (0 to 6) it sits in;
  /// unmodifiable and never decreasing.
  final List<int> slotOfBand;

  /// For each of the seven slots, the device bands sitting in it (indices,
  /// low to high; empty when none does).
  List<List<int>> get bandsInSlot => [
    for (var slot = 0; slot < EqPreset.bandCount; slot++)
      [
        for (var band = 0; band < slotOfBand.length; band++)
          if (slotOfBand[band] == slot) band,
      ],
  ];

  /// What each device band plays, in order, for the seven-slot [curve]: a
  /// [preset]'s curve read at the device's frequencies ([deviceGains]), a
  /// curve set by hand slot by slot ([directGains]).
  List<double> playedGains(List<double> curve, {required bool preset}) =>
      preset ? deviceGains(curve) : directGains(curve);

  /// The seven-slot [curve] read at each device band's frequency (see
  /// [curveAt]), within range. Throws [ArgumentError] unless [curve] has
  /// `EqPreset.bandCount` values.
  List<double> deviceGains(List<double> curve) => List.unmodifiable([
    for (final band in device.bands) _clamp(curveAt(curve, band.centerHz)),
  ]);

  /// Each device band at its slot's value of [curve], within range. Throws
  /// [ArgumentError] unless [curve] has `EqPreset.bandCount` values.
  List<double> directGains(List<double> curve) {
    _checkCurve(curve);
    return List.unmodifiable([
      for (final slot in slotOfBand) _clamp(curve[slot]),
    ]);
  }

  /// The device gains for [preset].
  List<double> presetGains(EqPreset preset) => deviceGains(preset.gainsDb);

  /// A seven-slot curve that plays [gainsDb] (one per device band) when set
  /// by hand ([directGains]): each slot holding bands takes their gain (the
  /// mean when it holds several), an empty slot the straight line between
  /// its neighbours on the log-frequency axis (flat beyond the outer ones),
  /// all within ±`EqPreset.maxGainDb`. Throws [ArgumentError] unless there
  /// is one gain per device band.
  List<double> curveFor(List<double> gainsDb) {
    if (gainsDb.length != slotOfBand.length) {
      throw ArgumentError.value(
        gainsDb,
        'gainsDb',
        'Needs ${slotOfBand.length} values, one per device band',
      );
    }
    final held = <int, double>{
      for (final (slot, bands) in bandsInSlot.indexed)
        if (bands.isNotEmpty)
          slot:
              bands.map((band) => gainsDb[band]).reduce((a, b) => a + b) /
              bands.length,
    };
    final filled = held.keys.toList()..sort();
    double at(int slot) {
      final known = held[slot];
      if (known != null) return known;
      final below = filled.lastWhere((s) => s < slot, orElse: () => -1);
      final above = filled.firstWhere((s) => s > slot, orElse: () => -1);
      if (below < 0) return held[above]!;
      if (above < 0) return held[below]!;
      final t =
          (_slotPitches[slot] - _slotPitches[below]) /
          (_slotPitches[above] - _slotPitches[below]);
      return held[below]! + (held[above]! - held[below]!) * t;
    }

    return List.unmodifiable([
      for (var slot = 0; slot < EqPreset.bandCount; slot++)
        at(slot).clamp(-EqPreset.maxGainDb, EqPreset.maxGainDb).toDouble(),
    ]);
  }

  double _clamp(double gain) => gain
      .clamp(
        math.max(device.minDb, -EqPreset.maxGainDb),
        math.min(device.maxDb, EqPreset.maxGainDb),
      )
      .toDouble();

  static void _checkCurve(List<double> curve) {
    if (curve.length != EqPreset.bandCount) {
      throw ArgumentError.value(
        curve,
        'curve',
        'Needs ${EqPreset.bandCount} values, one per band',
      );
    }
  }

  /// The seven-slot [curve] read at [hz]: straight lines between the slots
  /// on a log-frequency axis, the first slot's value below 60 Hz and the
  /// last one's above 15 kHz. Throws [ArgumentError] unless [curve] has
  /// `EqPreset.bandCount` values.
  static double curveAt(List<double> curve, double hz) {
    _checkCurve(curve);
    final pitch = _pitch(hz);
    if (pitch <= _slotPitches.first) return curve.first;
    if (pitch >= _slotPitches.last) return curve.last;
    var upper = 1;
    while (_slotPitches[upper] < pitch) {
      upper++;
    }
    final lower = upper - 1;
    final t =
        (pitch - _slotPitches[lower]) /
        (_slotPitches[upper] - _slotPitches[lower]);
    return curve[lower] + (curve[upper] - curve[lower]) * t;
  }

  static final List<double> _slotPitches = List.unmodifiable([
    for (final hz in EqPreset.bandFrequenciesHz) _pitch(hz.toDouble()),
  ]);

  /// Position on a log-frequency axis (octaves above 1 Hz).
  static double _pitch(double hz) => math.log(hz) / math.ln2;

  static int _nearestSlot(double pitch) {
    var best = 0;
    for (var slot = 1; slot < _slotPitches.length; slot++) {
      if ((_slotPitches[slot] - pitch).abs() <
          (_slotPitches[best] - pitch).abs()) {
        best = slot;
      }
    }
    return best;
  }

  /// A slot of its own for each of up to seven bands, in order, with the
  /// smallest total distance in pitch (dynamic programming over bands ×
  /// slots).
  static List<int> _ownSlots(List<double> pitches) {
    const slots = EqPreset.bandCount;
    final n = pitches.length;
    double distance(int band, int slot) =>
        (pitches[band] - _slotPitches[slot]).abs();
    // cost[b][s]: best total for bands 0..b with band b in slot s.
    final cost = List.generate(n, (_) => List.filled(slots, double.infinity));
    final from = List.generate(n, (_) => List.filled(slots, -1));
    for (var s = 0; s <= slots - n; s++) {
      cost[0][s] = distance(0, s);
    }
    for (var b = 1; b < n; b++) {
      for (var s = b; s <= slots - n + b; s++) {
        for (var p = b - 1; p < s; p++) {
          final total = cost[b - 1][p] + distance(b, s);
          if (total < cost[b][s]) {
            cost[b][s] = total;
            from[b][s] = p;
          }
        }
      }
    }
    var slot = n - 1;
    for (var s = n - 1; s < slots; s++) {
      if (cost[n - 1][s] < cost[n - 1][slot]) slot = s;
    }
    final result = List.filled(n, 0);
    for (var b = n - 1; b >= 0; b--) {
      result[b] = slot;
      slot = from[b][slot];
    }
    return result;
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
