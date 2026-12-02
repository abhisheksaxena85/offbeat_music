import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/output_volume.dart';

/// [OutputVolumeControl] through the app's Kotlin plugin (`OutputPlugin`,
/// channel `offbeat/output`, events `offbeat/output_volume`), WI-044.
///
/// Protocol: `volume()` → `{step: int, max: int}` (Android's
/// `STREAM_MUSIC` index and its maximum); `setVolume({step: int})` sets
/// the index (clamped, no system volume panel) and answers the volume
/// after it. The event channel sends `{step, max}` when listened to and on
/// every change after (a `Settings.System` content observer: the phone's
/// buttons, another app, this one). Errors: `badArguments`, `detached`,
/// `refused` (Android refused the change, e.g. a fixed-volume device).
final class ChannelOutputVolume implements OutputVolumeControl {
  ChannelOutputVolume({MethodChannel? channel, EventChannel? events})
    : _channel = channel ?? const MethodChannel(channelName),
      _events = events ?? const EventChannel(eventChannelName);

  static const channelName = 'offbeat/output';
  static const eventChannelName = 'offbeat/output_volume';

  final MethodChannel _channel;
  final EventChannel _events;

  /// [answer] (`{step, max}`) as an [OutputVolume]; a [StateError] when it
  /// is not one.
  static OutputVolume volumeOf(Object? answer) {
    if (answer is Map) {
      final step = answer['step'];
      final max = answer['max'];
      if (step is int && max is int && max > 0) {
        return OutputVolume(step.clamp(0, max), max);
      }
    }
    throw StateError('not a volume: $answer');
  }

  /// Asks `volume()` first, so a missing or failing plugin ends the stream
  /// with its error (the slider stays disabled) before the event channel
  /// is listened to (whose listen failure Flutter only reports).
  @override
  Stream<OutputVolume> watch() async* {
    var last = volumeOf(await _channel.invokeMethod<Object?>('volume'));
    yield last;
    await for (final event in _events.receiveBroadcastStream()) {
      final volume = volumeOf(event);
      if (volume == last) continue;
      last = volume;
      yield volume;
    }
  }

  @override
  Future<void> set(int step) =>
      _channel.invokeMethod<Object?>('setVolume', {'step': step});
}
