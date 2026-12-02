// WI-044 session 2: "Choose another device" through the Kotlin plugin's
// channel (`offbeat/output`, method `showSwitcher`), with a mock handler.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/channel_output_switcher.dart';
import 'package:offbeat_music/features/player/data/channel_output_volume.dart';
import 'package:offbeat_music/features/player/domain/output_switcher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel(ChannelOutputVolume.channelName);

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('pathOf reads each path the plugin answers, refuses anything '
      'else', () {
    expect(
      ChannelOutputSwitcher.pathOf('mediaRouter'),
      OutputSwitcherPath.mediaRouter,
    );
    expect(
      ChannelOutputSwitcher.pathOf('systemUi'),
      OutputSwitcherPath.systemUi,
    );
    expect(
      ChannelOutputSwitcher.pathOf('settingsPanel'),
      OutputSwitcherPath.settingsPanel,
    );
    expect(
      ChannelOutputSwitcher.pathOf('bluetoothSettings'),
      OutputSwitcherPath.bluetoothSettings,
    );
    expect(() => ChannelOutputSwitcher.pathOf('cast'), throwsStateError);
    expect(() => ChannelOutputSwitcher.pathOf(null), throwsStateError);
  });

  test('show: calls showSwitcher without arguments on the volume\'s '
      'channel and answers the path', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return 'systemUi';
    });
    expect(await ChannelOutputSwitcher().show(), OutputSwitcherPath.systemUi);
    expect(calls.single.method, 'showSwitcher');
    expect(calls.single.arguments, isNull);
  });

  test('show: no switcher on the phone, or no plugin, throws', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'unavailable');
    });
    await expectLater(
      ChannelOutputSwitcher().show(),
      throwsA(isA<PlatformException>()),
    );

    messenger.setMockMethodCallHandler(channel, null);
    await expectLater(
      ChannelOutputSwitcher().show(),
      throwsA(isA<MissingPluginException>()),
    );
  });
}
