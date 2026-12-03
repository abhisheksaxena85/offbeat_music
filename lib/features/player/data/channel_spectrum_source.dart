import 'package:flutter/services.dart';

import '../domain/spectrum.dart';

/// [SpectrumSource] through the app's Kotlin plugin (`WaveformPlugin`,
/// channel `offbeat/waveform`), WI-059.
///
/// Protocol: `spectrum({uri: String, path: String})` →
/// `{frames: int, ms: int}`: decodes the URI's first audio track from start
/// to end on the plugin's spectrum worker (one at a time, in the order
/// asked) and writes the spectrum file ([Spectrum.decode]'s format) to
/// `path` through `path.part`; `ms` is how long that took there.
/// `cancelSpectrum()` → null: every spectrum asked for and not answered
/// answers the error `cancelled`. Other errors: `badArguments`, `detached`,
/// `decodeFailed`.
final class ChannelSpectrumSource implements SpectrumSource {
  ChannelSpectrumSource({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'offbeat/waveform';

  final MethodChannel _channel;

  /// How long the last spectrum took on the device (device harness, AC2).
  Duration? lastMakeTime;

  /// Throws [SpectrumCancelled] when cancelled, a [PlatformException] when
  /// the plugin fails, and a [StateError] for an answer without a frame
  /// count.
  @override
  Future<int> make(Uri track, String path) async {
    final Map<String, Object?>? answer;
    try {
      answer = await _channel.invokeMapMethod<String, Object?>('spectrum', {
        'uri': track.toString(),
        'path': path,
      });
    } on PlatformException catch (e) {
      if (e.code == 'cancelled') throw const SpectrumCancelled();
      rethrow;
    }
    final frames = answer?['frames'];
    if (frames is! int) throw StateError('spectrum answered no frame count');
    final ms = answer?['ms'];
    if (ms is int) lastMakeTime = Duration(milliseconds: ms);
    return frames;
  }

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancelSpectrum');
}
