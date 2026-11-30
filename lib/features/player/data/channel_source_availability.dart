import 'package:flutter/services.dart';

import '../domain/source_availability.dart';

/// [SourceAvailability] through the app's Kotlin plugin (`SourceCheckPlugin`,
/// channel `offbeat/player_sources`), WI-024.
///
/// Protocol: `canOpen({uris: List<String>})` → `List<bool>`, one per URI in
/// order. A `content:` URI is opened through the content resolver (a deleted
/// track, or a row whose file is gone, answers false); a `file:` URI must
/// be a readable file; any other scheme answers false. Runs on the plugin's
/// worker thread.
final class ChannelSourceAvailability implements SourceAvailability {
  ChannelSourceAvailability({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'offbeat/player_sources';

  final MethodChannel _channel;

  /// Throws a [PlatformException] when the plugin fails, and a [StateError]
  /// when its answer does not have one value per source.
  @override
  Future<List<bool>> canOpen(List<Uri> sources) async {
    if (sources.isEmpty) return const [];
    final answer = await _channel.invokeListMethod<bool>('canOpen', {
      'uris': [for (final uri in sources) uri.toString()],
    });
    if (answer == null || answer.length != sources.length) {
      throw StateError(
        'canOpen answered ${answer?.length} values for ${sources.length} '
        'sources',
      );
    }
    return answer;
  }
}
