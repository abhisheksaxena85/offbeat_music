import 'package:flutter/services.dart';

import '../domain/cast_media_server.dart';

/// [CastMediaServer] through the app's Kotlin plugin (`CastServerPlugin`,
/// channel `offbeat/cast_server`), WI-062.
///
/// Protocol:
/// - `start()` → `{host, port}`; starts `CastFileServer` on the phone's
///   Wi-Fi (or Ethernet) IPv4 address with a new 128-bit token. On Android
///   17+ it first asks for `ACCESS_LOCAL_NETWORK` when not granted (the
///   server's connections need it). Errors: `noWifi`,
///   `localNetworkDenied`, `failed`.
/// - `serve({entries: [{key, source, kind}]})` → `[{key, url, contentType,
///   castable}]`; `kind` is `audio` or `image`. Audio: MediaStore's type,
///   and for MP4 files the codec read with `MediaExtractor` (AAC plays,
///   ALAC does not); images by their first bytes (JPEG, PNG, WebP). Only
///   castable entries get a URL (`http://<host>:<port>/<token>/<key>`).
///   Errors: `notRunning`, `badArgs`, `failed`.
/// - `stop()`: closes the socket and every open connection, forgets the
///   entries and the token.
final class ChannelCastMediaServer implements CastMediaServer {
  ChannelCastMediaServer({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'offbeat/cast_server';

  final MethodChannel _channel;

  @override
  Future<void> start() async {
    try {
      await _channel.invokeMethod<Object?>('start');
    } on PlatformException catch (error) {
      throw CastServerUnavailable(error.code);
    }
  }

  @override
  Future<Map<String, CastServedMedia>> serve(
    List<CastMediaEntry> entries,
  ) async {
    final answer = await _channel.invokeListMethod<Object?>('serve', {
      'entries': [
        for (final entry in entries)
          {
            'key': entry.key,
            'source': entry.source.toString(),
            'kind': entry.kind.name,
          },
      ],
    });
    final served = <String, CastServedMedia>{};
    for (final item in answer ?? const <Object?>[]) {
      final media = servedOf(item);
      if (media != null) served[media.key] = media;
    }
    return served;
  }

  /// One answer of `serve` as a [CastServedMedia]; null when malformed.
  static CastServedMedia? servedOf(Object? item) {
    if (item is! Map) return null;
    final key = item['key'];
    final type = item['contentType'];
    final castable = item['castable'];
    final url = item['url'];
    if (key is! String || type is! String || castable is! bool) return null;
    final parsed = url is String ? Uri.tryParse(url) : null;
    return CastServedMedia(
      key: key,
      contentType: type,
      castable: castable && parsed != null,
      url: castable ? parsed : null,
    );
  }

  @override
  Future<void> stop() => _channel.invokeMethod<void>('stop');
}
