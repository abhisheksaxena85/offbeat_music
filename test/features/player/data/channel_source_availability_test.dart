import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/channel_source_availability.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ChannelSourceAvailability.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void answer(Object? Function(MethodCall call) reply) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return reply(call);
    });
  }

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  final uris = [
    Uri.parse('content://media/external_primary/audio/media/12'),
    Uri.parse('content://media/1234-abcd/audio/media/7'),
    Uri.file('/data/user/0/app/cache/a.wav'),
  ];

  test('sends the URIs as text and returns one answer per URI', () async {
    answer((call) => [true, false, true]);

    final result = await ChannelSourceAvailability().canOpen(uris);

    expect(result, [true, false, true]);
    expect(calls.single.method, 'canOpen');
    expect(calls.single.arguments, {
      'uris': [
        'content://media/external_primary/audio/media/12',
        'content://media/1234-abcd/audio/media/7',
        'file:///data/user/0/app/cache/a.wav',
      ],
    });
  });

  test('no sources: no call', () async {
    answer((call) => <bool>[]);
    expect(await ChannelSourceAvailability().canOpen(const []), isEmpty);
    expect(calls, isEmpty);
  });

  test('a wrong number of answers is an error', () async {
    answer((call) => [true]);
    await expectLater(
      ChannelSourceAvailability().canOpen(uris),
      throwsStateError,
    );
  });

  test('a plugin error reaches the caller', () async {
    answer((call) => throw PlatformException(code: 'detached'));
    await expectLater(
      ChannelSourceAvailability().canOpen(uris),
      throwsA(isA<PlatformException>()),
    );
  });
}
