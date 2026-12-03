import 'package:flutter/services.dart';

import '../domain/sound_effects.dart';
import 'channel_device_effects.dart';

/// [SystemMono] through the app's Kotlin plugin (`EffectsPlugin`, channel
/// `offbeat/effects`), WI-058, ADR-011.
///
/// Protocol: `monoAudio()` → bool, or null when the phone does not let apps
/// read it (Android's `Settings.System` `master_mono`);
/// `openAccessibilitySettings()` → whether Accessibility settings opened.
final class ChannelSystemMono implements SystemMono {
  ChannelSystemMono({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel(ChannelDeviceEffects.channelName);

  final MethodChannel _channel;

  @override
  Future<bool?> get isOn => _channel.invokeMethod<bool>('monoAudio');

  @override
  Future<bool> openSettings() async =>
      await _channel.invokeMethod<bool>('openAccessibilitySettings') ?? false;
}
