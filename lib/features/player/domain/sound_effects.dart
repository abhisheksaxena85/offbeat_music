/// The equalizer's extra effects (S-50, WI-058, ADR-011): on / off switches
/// with fixed strengths, remembered per output with the equalizer.
enum SoundEffect {
  /// "Bass boost": Android's `BassBoost`.
  bassBoost,

  /// "Wider stereo": Android's `Virtualizer`.
  widerStereo;

  /// The strength the effect plays at, out of [maxStrength] (owner decision
  /// 2026-12-03: Bass boost 600, Wider stereo 700; tunable after the phone
  /// listening check).
  int get strength => switch (this) {
    SoundEffect.bassBoost => 600,
    SoundEffect.widerStereo => 700,
  };

  /// Android's full strength for both effects.
  static const maxStrength = 1000;
}

/// The device's effects as the handler drives them (ADR-011: Android's
/// `BassBoost` and `Virtualizer` on a player's audio session through the
/// app's `EffectsPlugin`; a fake in tests). Pure Dart: no plugin types cross
/// this interface.
abstract interface class DeviceEffects {
  /// The effects this phone can play; a switch is shown only for these.
  Future<Set<SoundEffect>> get available;

  /// Turns the effects in [on] on and every other one off. Completes when
  /// the device has them (or, before the player has an audio session, when
  /// they are kept for it); fails when the device refuses (the next call
  /// tries again).
  Future<void> apply(Set<SoundEffect> on);
}

/// The phone's own "Mono audio" (S-51 "Mono", ADR-011): Android has no
/// per-app mono, so the row shows the system's state and opens its setting.
abstract interface class SystemMono {
  /// Whether Mono audio is on; null when the phone does not tell.
  Future<bool?> get isOn;

  /// Opens the system's Accessibility settings, where Mono audio lives;
  /// false when none could be opened.
  Future<bool> openSettings();
}
