import 'package:offbeat_music/features/player/domain/sound_effects.dart';

/// A [DeviceEffects] for tests (WI-058): the phone has [has]; every
/// [apply] is recorded in [applied], and [on] is what plays now.
final class FakeDeviceEffects implements DeviceEffects {
  FakeDeviceEffects({Set<SoundEffect>? has})
    : has = has ?? SoundEffect.values.toSet();

  /// The effects the phone can play.
  Set<SoundEffect> has;

  /// Makes [available] fail (the phone cannot be asked).
  Object? availableError;

  /// Makes [apply] throw (the device refuses).
  Object? refuseWith;

  /// Every set of effects applied, in order.
  final applied = <Set<SoundEffect>>[];

  /// What plays now; null before the first [apply].
  Set<SoundEffect>? get on => applied.isEmpty ? null : applied.last;

  @override
  Future<Set<SoundEffect>> get available async {
    final error = availableError;
    if (error != null) throw error;
    return has;
  }

  @override
  Future<void> apply(Set<SoundEffect> on) async {
    final error = refuseWith;
    if (error != null) throw error;
    applied.add(Set.of(on));
  }
}

/// The phone's Mono audio for tests (WI-058): [state] is what it reports
/// (null: it does not tell); [opened] counts the Accessibility settings
/// opened.
final class FakeSystemMono implements SystemMono {
  FakeSystemMono([this.state = false]);

  bool? state;

  /// Makes [isOn] fail (no plugin).
  Object? error;

  int opened = 0;

  @override
  Future<bool?> get isOn async {
    final failure = error;
    if (failure != null) throw failure;
    return state;
  }

  @override
  Future<bool> openSettings() async {
    opened++;
    return true;
  }
}
