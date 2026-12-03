// WI-062 session 1: the cast providers over a fake CastService.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/cast_providers.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/cast.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_cast_media_server.dart';
import '../support/fake_cast_service.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_remote_player.dart';
import '../support/fake_source_availability.dart';

void main() {
  late FakeCastService cast;
  late FakeCastMediaServer server;
  late OffbeatAudioHandler handler;
  late ProviderContainer container;

  const tv = CastDevice(id: 'tv', name: 'Living room TV', model: 'Chromecast');
  const speaker = CastDevice(id: 'sp', name: 'Kitchen');

  setUp(() {
    cast = FakeCastService()..found = const [tv, speaker];
    server = FakeCastMediaServer();
    handler = OffbeatAudioHandler(
      FakePlaybackEngine(),
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    container = ProviderContainer(
      overrides: [
        castServiceProvider.overrideWithValue(cast),
        castMediaServerProvider.overrideWithValue(server),
        castRemotePlayerProvider.overrideWithValue(FakeRemotePlayer.new),
        audioHandlerProvider.overrideWithValue(handler),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await cast.dispose();
    await handler.dispose();
  });

  test('the session starts off and follows every change', () async {
    final seen = <CastSessionState>[];
    container.listen(
      castSessionProvider,
      (_, next) => next.whenData(seen.add),
      fireImmediately: true,
    );
    await pumpEventQueue();
    expect(seen, [CastSessionState.off]);

    cast.holdConnecting = true;
    expect(await cast.connect(tv), isTrue);
    cast.receiverConnected();
    await pumpEventQueue();
    cast.receiverEnded();
    await pumpEventQueue();
    expect(seen, [
      CastSessionState.off,
      const CastSessionState(CastConnection.connecting, device: tv),
      const CastSessionState(CastConnection.connected, device: tv),
      CastSessionState.off,
    ]);
  });

  test('devices are searched only while watched', () async {
    expect(cast.searches, 0);
    final sub = container.listen(castDevicesProvider, (_, _) {});
    await pumpEventQueue();
    expect(cast.searches, 1);
    expect(container.read(castDevicesProvider).value, [tv, speaker]);

    cast.found = const [tv];
    await pumpEventQueue();
    expect(container.read(castDevicesProvider).value, [tv]);

    sub.close();
    await pumpEventQueue();
    expect(cast.searches, 0);
  });

  test(
    'the device list starts the hand-over; casting follows the session',
    () async {
      final sub = container.listen(castDevicesProvider, (_, _) {});
      await pumpEventQueue();
      sub.close();
      await pumpEventQueue();
      // The list is closed; the hand-over still follows the session.
      await cast.connect(tv);
      await pumpEventQueue();
      await container.read(castHandoverProvider).settled;
      expect(server.running, isTrue);
      expect(handler.isCasting, isTrue);
    },
  );

  test('a phone that cannot cast lists no devices', () async {
    cast.available = false;
    final sub = container.listen(castDevicesProvider, (_, _) {});
    await pumpEventQueue();
    expect(container.read(castDevicesProvider).value, isEmpty);
    expect(await cast.connect(tv), isFalse);
    sub.close();
  });

  test('the fake: connect and disconnect, unknown devices refused', () async {
    expect(await cast.connect(const CastDevice(id: 'x', name: 'X')), isFalse);
    expect(await cast.connect(speaker), isTrue);
    expect(cast.session.isConnected, isTrue);
    await cast.disconnect();
    await cast.disconnect();
    expect(cast.disconnects, 1);
    expect(cast.session, CastSessionState.off);
  });
}
