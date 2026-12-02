import 'package:flutter/services.dart';

import '../domain/screen_awake.dart';

/// [ScreenAwake] through the app's Kotlin plugin (`ScreenPlugin`, channel
/// `offbeat/screen`), WI-044.
///
/// Protocol: `keepOn({on: bool})` sets (true) or clears (false)
/// `FLAG_KEEP_SCREEN_ON` on the activity's window and answers whether an
/// activity was there to take it (the plugin sets it again on the next
/// activity). Errors: `badArguments`.
final class ChannelScreenAwake implements ScreenAwake {
  ChannelScreenAwake({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'offbeat/screen';

  final MethodChannel _channel;

  @override
  Future<void> keepOn(bool on) =>
      _channel.invokeMethod<Object?>('keepOn', {'on': on});
}
