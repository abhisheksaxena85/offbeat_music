// WI-062 session 3 (AC1): the hand-over to a Cast receiver and back, with
// the phone's engine, the receiver and the file server faked.

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/cast_engine.dart';
import 'package:offbeat_music/features/player/data/cast_handover.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_failure.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_cast_media_server.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_remote_player.dart';
import '../support/fake_source_availability.dart';
import 'offbeat_audio_handler_test.dart' show item, uriOf;

void main() {
  late FakePlaybackEngine phone;
  late FakeAudioFocus focus;
  late FakeInterruptionPreferences preferences;
  late OffbeatAudioHandler handler;
  late FakeRemotePlayer remote;
  late FakeCastMediaServer server;
  late CastEngine engine;
  late List<PlaybackFailure> failures;
  final items = [for (var n = 1; n <= 5; n++) item(n)];

  setUp(() async {
    phone = FakePlaybackEngine();
    focus = FakeAudioFocus();
    preferences = FakeInterruptionPreferences();
    handler = OffbeatAudioHandler(
      phone,
      FakeSourceAvailability(),
      focus: focus,
      preferences: preferences,
    );
    remote = FakeRemotePlayer();
    server = FakeCastMediaServer();
    await server.start();
    engine = CastEngine(
      remote,
      server,
      infoOf: (source) => CastHandover.infoOf(handler.queue.value, source),
    );
    failures = [];
    handler.failures.listen(failures.add);
    await handler.updateQueue(items);
  });

  tearDown(() async {
    if (!phone.disposed) await handler.dispose();
  });

  /// The phone plays song 3 at 1:10, then casting starts.
  Future<void> castWhilePlaying() async {
    await handler.skipToQueueItem(2);
    await handler.play();
    phone.position = const Duration(minutes: 1, seconds: 10);
    phone.calls.clear();
    await handler.castTo(engine);
    remote.playing();
    await pumpEventQueue();
  }

  group('to the receiver', () {
    test('the phone pauses; the receiver takes the queue at the same song '
        'and position and plays', () async {
      await castWhilePlaying();
      expect(phone.calls, contains('pause'));
      expect(handler.isCasting, isTrue);
      expect(remote.loaded.single.title, 'Song 3');
      expect(remote.loadedAt, const Duration(minutes: 1, seconds: 10));
      expect(remote.calls, contains('play'));
      expect(engine.snapshot.index, 2);
      expect(handler.queue.value, items, reason: 'the queue is kept');
      expect(handler.playbackState.value.queueIndex, 2);
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.mediaItem.value, items[2]);
    });

    test('paused on the phone: the receiver loads paused', () async {
      await handler.skipToQueueItem(1);
      await handler.castTo(engine);
      expect(remote.loadedPlaying, isFalse);
      expect(remote.calls, isNot(contains('play')));
      expect(handler.playbackState.value.playing, isFalse);
    });

    test('the play order, shuffle, repeat and speed go along', () async {
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      await handler.setSpeed(1.25);
      final order = handler.playOrder;
      await handler.castTo(engine);
      expect(engine.playOrder, order);
      expect(
        handler.playbackState.value.shuffleMode,
        AudioServiceShuffleMode.all,
      );
      expect(
        handler.playbackState.value.repeatMode,
        AudioServiceRepeatMode.all,
      );
      expect(remote.rate, 1.25);
    });
  });

  group('controls while casting go to the receiver', () {
    setUp(castWhilePlaying);

    test('pause, play, seek, next, previous, a queue item', () async {
      remote.calls.clear();
      phone.calls.clear();
      await handler.pause();
      await handler.play();
      await handler.seek(const Duration(seconds: 30));
      await handler.skipToNext();
      expect(remote.loaded.single.title, 'Song 4');
      await handler.skipToPrevious(); // 0 s played: the song before.
      expect(remote.loaded.single.title, 'Song 3');
      await handler.skipToQueueItem(0);
      expect(remote.loaded.single.title, 'Song 1');
      expect(remote.calls, [
        'pause',
        'play',
        'seek 30',
        'load',
        'load',
        'load',
      ]);
      expect(phone.calls, isEmpty, reason: 'the phone stays out of it');
    });

    test('the notification follows the receiver', () async {
      remote.paused();
      await pumpEventQueue();
      expect(handler.playbackState.value.playing, isFalse);
      remote.playing();
      await pumpEventQueue();
      expect(handler.playbackState.value.playing, isTrue);
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      remote.advance();
      await pumpEventQueue();
      expect(handler.playbackState.value.queueIndex, 3);
      expect(handler.mediaItem.value, items[3]);
    });

    test(
      'phone calls and unplugged headphones do not pause the receiver',
      () async {
        remote.calls.clear();
        focus.interrupt(InterruptionKind.pause, begin: true);
        focus.unplug();
        await pumpEventQueue();
        expect(remote.calls, isEmpty);
      },
    );

    test('queue edits reach the receiver\'s engine', () async {
      await handler.addToQueue([item(9)]);
      expect(engine.playOrder, hasLength(6));
      expect(handler.queue.value.last.id, 'ms:9');
    });
  });

  group('back to the phone', () {
    test('the phone takes the queue at the receiver\'s song and position, '
        'paused, with its play order', () async {
      await castWhilePlaying();
      await handler.skipToNext();
      remote.playing();
      remote.at(const Duration(seconds: 47));
      await pumpEventQueue();
      phone.calls.clear();

      await handler.endCast();
      expect(handler.isCasting, isFalse);
      expect(phone.calls, contains('setSources(5, index: 3)'));
      // The receiver's last report, plus the moment since (wall clock).
      expect(phone.position.inSeconds, 47);
      expect(phone.calls, isNot(contains('play')));
      expect(handler.queue.value, items);
      expect(handler.playbackState.value.queueIndex, 3);
      expect(handler.playbackState.value.playing, isFalse);

      // Controls go to the phone again.
      phone.calls.clear();
      remote.calls.clear();
      await handler.play();
      expect(phone.calls, ['play']);
      expect(remote.calls, isEmpty);
    });

    test('with shuffle on, the receiver\'s play order comes back', () async {
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await handler.castTo(engine);
      final order = engine.playOrder;
      phone.calls.clear();
      await handler.endCast();
      final load = phone.calls.singleWhere((c) => c.startsWith('setSources'));
      expect(load, contains('order: $order'));
    });

    test('not casting: endCast does nothing', () async {
      phone.calls.clear();
      await handler.endCast();
      expect(phone.calls, isEmpty);
    });
  });

  group('songs the receiver cannot play', () {
    test('skipped with a message (one failure each)', () async {
      server.notCastable.add(uriOf(4));
      await castWhilePlaying();
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      remote.advance();
      await pumpEventQueue();
      expect(handler.playbackState.value.queueIndex, 4);
      expect(failures, hasLength(1));
      expect(failures.single.cause, PlaybackFailureCause.notCastable);
      expect(failures.single.item.id, 'ms:4');
      expect(failures.single.skipped, isTrue);
    });

    test('nothing castable left: an error state, playback stops', () async {
      server.notCastable.addAll([uriOf(3), uriOf(4), uriOf(5)]);
      await castWhilePlaying();
      await pumpEventQueue();
      expect(failures.map((f) => f.item.id), ['ms:3', 'ms:4', 'ms:5']);
      expect(failures.every((f) => !f.skipped), isTrue);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.error,
      );
    });
  });
}
