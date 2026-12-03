// WI-062 session 3: the hand-over follows the cast session: the file
// server runs only while a session is active (AC2), playback moves to the
// receiver and back (AC1).

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/cast_handover.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/cast.dart';
import 'package:offbeat_music/features/player/domain/cast_media_server.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_cast_media_server.dart';
import '../support/fake_cast_service.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_remote_player.dart';
import '../support/fake_source_availability.dart';
import 'offbeat_audio_handler_test.dart' show item;

void main() {
  late FakePlaybackEngine phone;
  late OffbeatAudioHandler handler;
  late FakeCastService cast;
  late FakeCastMediaServer server;
  late List<FakeRemotePlayer> players;
  late CastHandover handover;
  late List<Object> problems;
  const tv = CastDevice(id: 'tv', name: 'Living room TV');
  const speaker = CastDevice(id: 'sp', name: 'Kitchen');

  setUp(() async {
    phone = FakePlaybackEngine();
    handler = OffbeatAudioHandler(
      phone,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    await handler.updateQueue([item(1), item(2), item(3)]);
    cast = FakeCastService()..found = const [tv, speaker];
    server = FakeCastMediaServer();
    players = [];
    handover = CastHandover(
      cast: cast,
      server: server,
      handler: handler,
      remotePlayer: () {
        final player = FakeRemotePlayer();
        players.add(player);
        return player;
      },
    )..attach();
    problems = [];
    handover.problems.listen(problems.add);
  });

  tearDown(() async {
    await handover.dispose();
    await cast.dispose();
    if (!phone.disposed) await handler.dispose();
  });

  Future<void> settle() async {
    await pumpEventQueue();
    await handover.settled;
    await pumpEventQueue();
  }

  test('nothing runs while not casting', () async {
    await settle();
    expect(server.starts, 0);
    expect(handler.isCasting, isFalse);
  });

  test('connected: the server starts, then the receiver takes over', () async {
    cast.holdConnecting = true;
    await cast.connect(tv);
    await settle();
    expect(server.running, isFalse, reason: 'not before the receiver answers');

    cast.receiverConnected();
    await settle();
    expect(server.running, isTrue);
    expect(handler.isCasting, isTrue);
    expect(handover.casting, isTrue);
    expect(players.single.loaded.single.title, 'Song 1');
    expect(
      server.served.first.source,
      Uri.parse('content://media/external/audio/1'),
    );
  });

  test('the session ends: the phone takes over and the server stops', () async {
    await cast.connect(tv);
    await settle();
    phone.calls.clear();

    await cast.disconnect();
    await settle();
    expect(handler.isCasting, isFalse);
    expect(server.running, isFalse);
    expect(server.stops, 1);
    expect(phone.calls, contains('setSources(3, index: 0)'));
  });

  test('the receiver ends it (switched off, Wi-Fi lost): the same', () async {
    await cast.connect(tv);
    await settle();
    cast.receiverEnded();
    await settle();
    expect(handler.isCasting, isFalse);
    expect(server.running, isFalse);
  });

  test('a new session gets a new server session (new token)', () async {
    await cast.connect(tv);
    await settle();
    final firstUrl = players.single.loaded.single.url;
    await cast.disconnect();
    await settle();
    await cast.connect(speaker);
    await settle();
    expect(server.starts, 2);
    expect(players, hasLength(2));
    expect(players.last.loaded.single.url, isNot(firstUrl));
  });

  test(
    'no Wi-Fi address: casting is stopped and the problem reported',
    () async {
      server.startError = const CastServerUnavailable('noWifi');
      await cast.connect(tv);
      await settle();
      expect(handler.isCasting, isFalse);
      expect(cast.disconnects, 1);
      expect(problems.single, isA<CastServerUnavailable>());
    },
  );

  test('infoOf answers from the queue item playing the source', () {
    final queue = [
      item(1),
      MediaItem(
        id: 'ms:2',
        title: 'Two',
        artist: 'Artist',
        album: 'Album',
        artUri: Uri.file('/art/2.jpg'),
        duration: const Duration(minutes: 4),
        extras: {OffbeatMediaItems.uriKey: 'content://x/2'},
      ),
    ];
    final info = CastHandover.infoOf(queue, Uri.parse('content://x/2'));
    expect(info.title, 'Two');
    expect(info.art, Uri.file('/art/2.jpg'));
    expect(info.length, const Duration(minutes: 4));
    expect(CastHandover.infoOf(queue, Uri.parse('content://x/9')).title, '');
  });
}
