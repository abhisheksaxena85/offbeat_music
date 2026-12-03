import '../../player/domain/sound_effects.dart';

/// The equalizer's effect switches of one output route (S-50, WI-058):
/// "Bass boost" and "Wider stereo", each on or off. Remembered per route id
/// with the equalizer (`EqSettings`, WI-041).
final class EffectSettings {
  const EffectSettings({this.bassBoost = false, this.widerStereo = false});

  /// The effects in [on] switched on, the others off.
  factory EffectSettings.of(Set<SoundEffect> on) => EffectSettings(
    bassBoost: on.contains(SoundEffect.bassBoost),
    widerStereo: on.contains(SoundEffect.widerStereo),
  );

  /// What a route has until the person changes it: both off (not drawn on
  /// `B-S50-Equalizer` as on for a fresh output).
  static const EffectSettings initial = EffectSettings();

  final bool bassBoost;
  final bool widerStereo;

  /// Whether [effect] is switched on.
  bool isOn(SoundEffect effect) => switch (effect) {
    SoundEffect.bassBoost => bassBoost,
    SoundEffect.widerStereo => widerStereo,
  };

  /// The effects switched on.
  Set<SoundEffect> get on => {
    for (final effect in SoundEffect.values)
      if (isOn(effect)) effect,
  };

  /// These settings with [effect] switched [enabled].
  EffectSettings withEffect(SoundEffect effect, {required bool enabled}) =>
      EffectSettings.of(enabled ? (on..add(effect)) : (on..remove(effect)));

  @override
  bool operator ==(Object other) =>
      other is EffectSettings &&
      other.bassBoost == bassBoost &&
      other.widerStereo == widerStereo;

  @override
  int get hashCode => Object.hash(bassBoost, widerStereo);

  @override
  String toString() =>
      'EffectSettings(bassBoost: $bassBoost, widerStereo: $widerStereo)';
}
