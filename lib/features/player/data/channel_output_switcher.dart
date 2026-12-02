import 'package:flutter/services.dart';

import '../domain/output_switcher.dart';
import 'channel_output_volume.dart';

/// [OutputSwitcher] through the app's Kotlin plugin (`OutputPlugin`, the
/// same channel as the volume, `offbeat/output`), WI-044.
///
/// Protocol: `showSwitcher()` opens the first that works of MediaRouter2's
/// output switcher (API 34+), System UI's media output dialog (API 31+),
/// Settings' media output panel (API 30) and Bluetooth settings, and
/// answers its [OutputSwitcherPath] name (`mediaRouter`, `systemUi`,
/// `settingsPanel`, `bluetoothSettings`). Errors: `detached`, `unavailable`
/// (none could be opened).
final class ChannelOutputSwitcher implements OutputSwitcher {
  ChannelOutputSwitcher({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel(ChannelOutputVolume.channelName);

  final MethodChannel _channel;

  /// [answer] as an [OutputSwitcherPath]; a [StateError] when it is not
  /// one.
  static OutputSwitcherPath pathOf(Object? answer) {
    for (final path in OutputSwitcherPath.values) {
      if (path.name == answer) return path;
    }
    throw StateError('not an output switcher path: $answer');
  }

  @override
  Future<OutputSwitcherPath> show() async =>
      pathOf(await _channel.invokeMethod<Object?>('showSwitcher'));
}
