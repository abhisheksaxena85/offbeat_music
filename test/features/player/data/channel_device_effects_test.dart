// WI-058 session 1: Bass boost and Wider stereo through the Kotlin plugin's
// channel (`offbeat/effects`), with a fake channel: availability, effects
// sent to the player's audio session (also one that arrives later or is
// replaced), only changes sent, a refused change tried again; the system's
// Mono audio read and its settings opened.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/channel_device_effects.dart';
import 'package:offbeat_music/features/player/data/channel_system_mono.dart';
import 'package:offbeat_music/features/player/domain/sound_effects.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel(ChannelDeviceEffects.channelName);

  late List<MethodCall> calls;
  late StreamController<int?> sessions;
  Object? refuse;
  Map<String, Object?> available = {'bassBoost': true, 'widerStereo': true};

  setUp(() {
    calls = [];
    refuse = null;
    available = {'bassBoost': true, 'widerStereo': true};
    sessions = StreamController<int?>.broadcast();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (refuse != null && call.method == 'apply') {
        throw PlatformException(code: 'refused');
      }
      return switch (call.method) {
        'available' => available,
        'apply' || 'state' => {'bassBoost': null, 'widerStereo': null},
        'monoAudio' => true,
        'openAccessibilitySettings' => true,
        _ => null,
      };
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await sessions.close();
  });

  Future<void> settle() => pumpEventQueue();

  Map<String, Object?> applyArgs(int session, int bass, int wide) => {
    'session': session,
    'bassBoost': bass,
    'widerStereo': wide,
  };

  List<Object?> sent() => [
    for (final call in calls)
      if (call.method != 'available') [call.method, call.arguments],
  ];

  test('effect strengths are the owner\'s fixed ones', () {
    expect(SoundEffect.bassBoost.strength, 600);
    expect(SoundEffect.widerStereo.strength, 700);
    expect(SoundEffect.maxStrength, 1000);
  });

  group('available', () {
    test('reads which effects the phone has, once', () async {
      available = {'bassBoost': true, 'widerStereo': false};
      final effects = ChannelDeviceEffects(sessions.stream);
      expect(await effects.available, {SoundEffect.bassBoost});
      expect(await effects.available, {SoundEffect.bassBoost});
      expect(calls.where((c) => c.method == 'available'), hasLength(1));
    });

    test('none when the phone has neither', () async {
      available = {'bassBoost': false, 'widerStereo': false};
      expect(await ChannelDeviceEffects(sessions.stream).available, isEmpty);
    });

    test('no plugin: fails, and the next read asks again', () async {
      messenger.setMockMethodCallHandler(channel, null);
      final effects = ChannelDeviceEffects(sessions.stream);
      await expectLater(
        effects.available,
        throwsA(isA<MissingPluginException>()),
      );
      messenger.setMockMethodCallHandler(channel, (call) async => available);
      expect(await effects.available, SoundEffect.values.toSet());
    });
  });

  group('apply', () {
    test('goes to the player\'s session with the fixed strengths', () async {
      final effects = ChannelDeviceEffects(sessions.stream);
      sessions.add(17);
      await settle();
      await effects.apply({SoundEffect.bassBoost});
      await effects.apply(SoundEffect.values.toSet());
      await effects.apply({});
      expect(sent(), [
        ['apply', applyArgs(17, 600, 0)],
        ['apply', applyArgs(17, 600, 700)],
        ['apply', applyArgs(17, 0, 0)],
      ]);
    });

    test(
      'before the player has a session: kept, sent when it has one',
      () async {
        final effects = ChannelDeviceEffects(sessions.stream);
        await effects.apply({SoundEffect.widerStereo});
        expect(sent(), isEmpty);
        sessions.add(null);
        sessions.add(0); // just_audio reports 0 / null before loading
        await settle();
        expect(sent(), isEmpty);
        sessions.add(21);
        await settle();
        expect(sent(), [
          ['apply', applyArgs(21, 0, 700)],
        ]);
      },
    );

    test('everything off on a new session sends nothing', () async {
      final effects = ChannelDeviceEffects(sessions.stream);
      await effects.apply({});
      sessions.add(5);
      await settle();
      await effects.apply({});
      expect(sent(), isEmpty);
    });

    test('the same effects again are not sent again', () async {
      final effects = ChannelDeviceEffects(sessions.stream);
      sessions.add(9);
      await effects.apply({SoundEffect.bassBoost});
      await effects.apply({SoundEffect.bassBoost});
      sessions.add(9);
      await settle();
      expect(sent(), [
        ['apply', applyArgs(9, 600, 0)],
      ]);
    });

    test('a new session: the old one is released, the effects move', () async {
      final effects = ChannelDeviceEffects(sessions.stream);
      sessions.add(9);
      await effects.apply({SoundEffect.bassBoost});
      sessions.add(12);
      await settle();
      expect(sent(), [
        ['apply', applyArgs(9, 600, 0)],
        [
          'release',
          {'session': 9},
        ],
        ['apply', applyArgs(12, 600, 0)],
      ]);
    });

    test('a refused change fails, and the next one is sent', () async {
      final effects = ChannelDeviceEffects(sessions.stream);
      sessions.add(4);
      await settle();
      refuse = true;
      await expectLater(
        effects.apply({SoundEffect.bassBoost}),
        throwsA(isA<PlatformException>()),
      );
      refuse = null;
      await effects.apply({SoundEffect.bassBoost});
      expect(sent(), [
        ['apply', applyArgs(4, 600, 0)],
        ['apply', applyArgs(4, 600, 0)],
      ]);
    });

    test('dispose releases the session', () async {
      final effects = ChannelDeviceEffects(sessions.stream);
      sessions.add(4);
      await settle();
      await effects.apply({SoundEffect.widerStereo});
      await effects.dispose();
      expect(sent().last, [
        'release',
        {'session': 4},
      ]);
    });
  });

  test('state reads the session back; null before it has one', () async {
    final effects = ChannelDeviceEffects(sessions.stream);
    expect(await effects.state(), isNull);
    sessions.add(33);
    await settle();
    expect(await effects.state(), {'bassBoost': null, 'widerStereo': null});
    expect(sent().last, [
      'state',
      {'session': 33},
    ]);
  });

  group('system Mono', () {
    test('reads its state and opens Accessibility settings', () async {
      final mono = ChannelSystemMono();
      expect(await mono.isOn, isTrue);
      expect(await mono.openSettings(), isTrue);
      expect(calls.map((c) => c.method), [
        'monoAudio',
        'openAccessibilitySettings',
      ]);
    });

    test('unknown state reads as null', () async {
      messenger.setMockMethodCallHandler(channel, (call) async => null);
      expect(await ChannelSystemMono().isOn, isNull);
      expect(await ChannelSystemMono().openSettings(), isFalse);
    });
  });
}
