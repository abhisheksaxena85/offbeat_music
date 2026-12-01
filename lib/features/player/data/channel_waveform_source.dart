import 'package:flutter/services.dart';

import '../domain/waveform.dart';

/// [WaveformSource] through the app's Kotlin plugin (`WaveformPlugin`,
/// channel `offbeat/waveform`), WI-036.
///
/// Protocol: `levels({uri: String, count: int})` →
/// `{levels: List<double>, ms: int}`: `count` levels (1–4096) from the start of the URI's first
/// audio track to its end, each the RMS of all channels' samples in its
/// share of the track's length (0–1 of full scale), decoded with
/// MediaExtractor + MediaCodec on the plugin's one worker thread; `ms` is
/// how long the decoding took there. Errors: `badArguments`, `detached`,
/// `decodeFailed` (the file cannot be opened or decoded).
final class ChannelWaveformSource implements WaveformSource {
  ChannelWaveformSource({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'offbeat/waveform';

  final MethodChannel _channel;

  /// How long the last waveform took to decode on the device (for the
  /// device harness; AC2).
  Duration? lastDecodeTime;

  /// Throws a [PlatformException] when the plugin fails, and a [StateError]
  /// when its answer does not have [count] levels.
  @override
  Future<List<double>> levels(Uri track, {required int count}) async {
    final answer = await _channel.invokeMapMethod<String, Object?>('levels', {
      'uri': track.toString(),
      'count': count,
    });
    final levels = (answer?['levels'] as List<Object?>?)
        ?.map((v) => (v! as num).toDouble())
        .toList();
    if (levels == null || levels.length != count) {
      throw StateError('levels answered ${levels?.length} values for $count');
    }
    final ms = answer?['ms'];
    if (ms is int) lastDecodeTime = Duration(milliseconds: ms);
    return levels;
  }
}
