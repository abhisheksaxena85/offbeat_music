// WI-044 session 3: Car mode keeps the screen on through the Kotlin
// plugin's channel (`offbeat/screen`), with a mock handler.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/channel_screen_awake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel(ChannelScreenAwake.channelName);

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('keepOn sends {on} to keepOn', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
    await ChannelScreenAwake().keepOn(true);
    await ChannelScreenAwake().keepOn(false);
    expect(calls.map((c) => c.method), ['keepOn', 'keepOn']);
    expect(calls.map((c) => c.arguments), [
      {'on': true},
      {'on': false},
    ]);
  });

  test('no plugin: keepOn throws (Car mode ignores it)', () async {
    await expectLater(
      ChannelScreenAwake().keepOn(true),
      throwsA(isA<MissingPluginException>()),
    );
  });
}
