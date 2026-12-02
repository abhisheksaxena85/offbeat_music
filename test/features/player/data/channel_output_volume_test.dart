// WI-044 session 1: the phone's media volume through the Kotlin plugin's
// channels (`offbeat/output`, `offbeat/output_volume`), with mock handlers.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/channel_output_volume.dart';
import 'package:offbeat_music/features/player/domain/output_volume.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel(ChannelOutputVolume.channelName);
  const events = EventChannel(ChannelOutputVolume.eventChannelName);

  late List<MethodCall> calls;
  late Map<String, int> phone;
  MockStreamHandlerEventSink? sink;

  setUp(() {
    calls = [];
    phone = {'step': 9, 'max': 15};
    sink = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'setVolume') {
        phone = {'step': call.arguments['step'] as int, 'max': 15};
      }
      return phone;
    });
    messenger.setMockStreamHandler(
      events,
      MockStreamHandler.inline(
        onListen: (arguments, events) {
          sink = events;
          events.success(phone);
        },
      ),
    );
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockStreamHandler(events, null);
  });

  test('OutputVolume: fraction and whole percent', () {
    const volume = OutputVolume(9, 15);
    expect(volume.fraction, 0.6);
    expect(volume.percent, 60);
    expect(const OutputVolume(1, 15).percent, 7);
    expect(const OutputVolume(0, 25).percent, 0);
    expect(const OutputVolume(25, 25).percent, 100);
  });

  test('volumeOf reads {step, max}, clamps the step, refuses anything '
      'else', () {
    expect(
      ChannelOutputVolume.volumeOf({'step': 4, 'max': 15}),
      const OutputVolume(4, 15),
    );
    expect(
      ChannelOutputVolume.volumeOf({'step': 20, 'max': 15}),
      const OutputVolume(15, 15),
    );
    expect(() => ChannelOutputVolume.volumeOf(null), throwsStateError);
    expect(
      () => ChannelOutputVolume.volumeOf({'step': 1, 'max': 0}),
      throwsStateError,
    );
    expect(
      () => ChannelOutputVolume.volumeOf({'step': '1', 'max': 15}),
      throwsStateError,
    );
  });

  test('watch: the volume now, then each change once', () async {
    final seen = <OutputVolume>[];
    final subscription = ChannelOutputVolume().watch().listen(seen.add);
    await pumpEventQueue();
    expect(calls.single.method, 'volume');
    expect(seen, [const OutputVolume(9, 15)], reason: 'not twice');

    sink!.success({'step': 3, 'max': 15});
    sink!.success({'step': 3, 'max': 15});
    sink!.success({'step': 9, 'max': 15});
    await pumpEventQueue();
    expect(seen, const [
      OutputVolume(9, 15),
      OutputVolume(3, 15),
      OutputVolume(9, 15),
    ]);
    // The mock event channel's cancel reply never comes back in the test
    // binding; the platform answers it.
    unawaited(subscription.cancel());
  });

  test('set sends the step', () async {
    await ChannelOutputVolume().set(4);
    expect(calls.single.method, 'setVolume');
    expect(calls.single.arguments, {'step': 4});
  });

  test('no plugin: the stream ends with the error, the events are not '
      'listened to', () async {
    messenger.setMockMethodCallHandler(channel, null);
    final errors = <Object>[];
    final done = Completer<void>();
    ChannelOutputVolume().watch().listen(
      (_) {},
      onError: errors.add,
      onDone: done.complete,
    );
    await done.future;
    expect(errors.single, isA<MissingPluginException>());
    expect(sink, isNull);
  });
}
