// WI-062 session 2: the Cast file server through the Kotlin plugin's
// channel (`offbeat/cast_server`), with a mock handler. The server itself
// (ranges, token, stop) is tested on the JVM: CastFileServerTest.kt.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/channel_cast_media_server.dart';
import 'package:offbeat_music/features/player/domain/cast_media_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel(ChannelCastMediaServer.channelName);

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('start, serve and stop send the protocol', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'start' => {'host': '192.168.1.20', 'port': 40123},
        'serve' => [
          {
            'key': 'e1',
            'url': 'http://192.168.1.20:40123/abc/e1',
            'contentType': 'audio/flac',
            'castable': true,
          },
          {
            'key': 'e2',
            'url': null,
            'contentType': 'audio/mp4',
            'castable': false,
          },
          {'key': 'broken'},
        ],
        _ => null,
      };
    });
    final server = ChannelCastMediaServer();
    await server.start();
    final served = await server.serve([
      CastMediaEntry(key: 'e1', source: Uri.parse('content://media/1')),
      CastMediaEntry(key: 'e2', source: Uri.parse('content://media/2')),
      CastMediaEntry(
        key: 'a1',
        source: Uri.file('/data/art/1.jpg'),
        kind: CastMediaKind.image,
      ),
    ]);
    await server.stop();

    expect(calls.map((c) => c.method), ['start', 'serve', 'stop']);
    expect(calls[1].arguments, {
      'entries': [
        {'key': 'e1', 'source': 'content://media/1', 'kind': 'audio'},
        {'key': 'e2', 'source': 'content://media/2', 'kind': 'audio'},
        {'key': 'a1', 'source': 'file:///data/art/1.jpg', 'kind': 'image'},
      ],
    });
    expect(served.keys, ['e1', 'e2']);
    expect(
      served['e1'],
      CastServedMedia(
        key: 'e1',
        contentType: 'audio/flac',
        castable: true,
        url: Uri.parse('http://192.168.1.20:40123/abc/e1'),
      ),
    );
    expect(served['e2']!.castable, isFalse);
    expect(served['e2']!.url, isNull);
  });

  test('no Wi-Fi: start throws CastServerUnavailable', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'noWifi'),
    );
    await expectLater(
      ChannelCastMediaServer().start(),
      throwsA(
        isA<CastServerUnavailable>().having(
          (e) => e.reason,
          'reason',
          'noWifi',
        ),
      ),
    );
  });

  test('a castable answer without a URL is not castable', () {
    expect(
      ChannelCastMediaServer.servedOf({
        'key': 'e',
        'contentType': 'audio/mpeg',
        'castable': true,
        'url': null,
      })!.castable,
      isFalse,
    );
    expect(ChannelCastMediaServer.servedOf('nonsense'), isNull);
  });
}
