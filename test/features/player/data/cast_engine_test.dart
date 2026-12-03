// WI-062 session 3: the engine that plays the queue on a Cast receiver,
// over a fake receiver and a fake file server.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/cast_engine.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';

import '../support/fake_cast_media_server.dart';
import '../support/fake_remote_player.dart';

Uri song(int n) => Uri.parse('content://media/external/audio/$n');

void main() {
  late FakeRemotePlayer remote;
  late FakeCastMediaServer server;
  late CastEngine engine;
  late List<EngineSnapshot> snapshots;
  late List<Object> errors;
  late List<int> advances;
  late List<NotCastable> skipped;
  var now = DateTime(2026, 12, 4, 12);

  ({String title, String? artist, String? album, Uri? art, Duration? length})
  info(Uri source) => (
    title: 'Song ${source.pathSegments.last}',
    artist: 'Test Artist',
    album: 'Test Album',
    art: source == song(2)
        ? null
        : Uri.file('/art/${source.pathSegments.last}.jpg'),
    length: const Duration(minutes: 3),
  );

  setUp(() async {
    remote = FakeRemotePlayer();
    server = FakeCastMediaServer();
    await server.start();
    engine = CastEngine(
      remote,
      server,
      infoOf: info,
      now: () => now,
      random: Random(1),
    );
    snapshots = [];
    errors = [];
    advances = [];
    skipped = [];
    engine.snapshots.listen(snapshots.add, onError: errors.add);
    engine.autoAdvances.listen(advances.add);
    engine.notCastable.listen(skipped.add);
  });

  tearDown(() => engine.dispose());

  final five = [for (var n = 1; n <= 5; n++) song(n)];

  /// The receiver's URL of the queue's entry at [index] (keys follow the
  /// order entries were created in: e0, e1…).
  Uri url(String key) => server.urlOf(key);

  group('loading', () {
    test('setSources loads only the current song at the position, paused, '
        'with title, artist, album, picture and length', () async {
      await engine.setSources(
        five,
        index: 2,
        position: const Duration(seconds: 42),
      );
      expect(remote.calls, ['load']);
      expect(remote.loadedPlaying, isFalse);
      expect(remote.loadedAt, const Duration(seconds: 42));
      final item = remote.loaded.single;
      expect(item.url, url('e2'));
      expect(item.title, 'Song 3');
      expect(item.artist, 'Test Artist');
      expect(item.album, 'Test Album');
      expect(item.artUrl, url('ae2'));
      expect(item.contentType, 'audio/mpeg');
      expect(item.duration, const Duration(minutes: 3));
      expect(engine.snapshot.index, 2);
      expect(engine.snapshot.playing, isFalse);
      expect(engine.position, const Duration(seconds: 42));
    });

    test(
      'the server is asked about a few songs ahead, with pictures',
      () async {
        await engine.setSources(five, index: 0);
        final keys = server.served.map((e) => e.key).toList();
        expect(keys, containsAllInOrder(['e0', 'ae0', 'e1', 'e2']));
        expect(keys, isNot(contains('ae1')), reason: 'song 2 has no picture');
      },
    );

    test('a song without a picture is sent without one', () async {
      await engine.setSources(five, index: 1);
      expect(remote.loaded.single.artUrl, isNull);
    });

    test('an empty queue stops the receiver', () async {
      await engine.setSources(const []);
      expect(remote.calls, ['stop']);
      expect(engine.snapshot.index, isNull);
    });

    test(
      'a given play order is kept; else shuffle starts at the index',
      () async {
        await engine.setShuffle(true);
        await engine.setSources(five, index: 3, playOrder: [3, 1, 4, 0, 2]);
        expect(engine.playOrder, [3, 1, 4, 0, 2]);
        await engine.setSources(five, index: 2);
        expect(engine.playOrder.first, 2);
        expect(engine.playOrder.toSet(), {0, 1, 2, 3, 4});
      },
    );
  });

  group('transport', () {
    setUp(() async {
      await engine.setSources(five, index: 0);
      remote.paused();
      remote.calls.clear();
    });

    test('play and pause go to the receiver; its own state wins', () async {
      await engine.play();
      expect(remote.calls, ['play']);
      remote.playing();
      expect(engine.snapshot.playing, isTrue);
      expect(engine.snapshot.processing, EngineProcessing.ready);
      await engine.pause();
      expect(remote.calls, ['play', 'pause']);
      remote.paused();
      expect(engine.snapshot.playing, isFalse);
      // Paused from the TV's remote: the phone shows it.
      remote.playing();
      remote.paused();
      expect(engine.snapshot.playing, isFalse);
    });

    test('a seek in the song goes to the receiver', () async {
      await engine.seek(const Duration(seconds: 30));
      expect(remote.calls, ['seek 30']);
      expect(engine.position, const Duration(seconds: 30));
    });

    test('a seek to another song loads it, keeping play or pause', () async {
      await engine.play();
      remote.playing();
      remote.calls.clear();
      await engine.seek(Duration.zero, index: 3);
      expect(remote.calls, ['load']);
      expect(remote.loaded.single.url, url('e3'));
      expect(remote.loadedPlaying, isTrue);
      expect(engine.snapshot.index, 3);
    });

    test('the position moves with the clock between reports', () async {
      await engine.play();
      remote.playing();
      remote.at(const Duration(seconds: 10));
      now = now.add(const Duration(milliseconds: 400));
      expect(engine.position, const Duration(seconds: 10, milliseconds: 400));
      await engine.pause();
      now = now.add(const Duration(seconds: 5));
      expect(engine.position, const Duration(seconds: 10, milliseconds: 400));
    });

    test('speed goes to the receiver; volume does not', () async {
      await engine.setSpeed(1.5);
      await engine.setVolume(0.2);
      expect(remote.calls, ['rate 1.5']);
    });

    test('stop stops the receiver; play loads the song again', () async {
      remote.at(const Duration(seconds: 20));
      await engine.stop();
      expect(remote.calls, ['stop']);
      expect(engine.snapshot.processing, EngineProcessing.idle);
      await engine.play();
      expect(remote.calls.last, 'load');
      expect(remote.loadedAt, const Duration(seconds: 20));
      expect(remote.loadedPlaying, isTrue);
    });
  });

  group('moving on', () {
    setUp(() async {
      await engine.setSources(five, index: 0);
      await engine.play();
      remote.playing();
      remote.calls.clear();
    });

    test('the next song is sent 15 s before the end, once', () async {
      remote.at(const Duration(minutes: 2));
      await pumpEventQueue();
      expect(remote.calls, isEmpty);
      remote.at(const Duration(minutes: 2, seconds: 46));
      remote.at(const Duration(minutes: 2, seconds: 47));
      await pumpEventQueue();
      expect(remote.calls, ['append']);
      expect(remote.appended.single.url, url('e1'));
    });

    test('when the receiver moves on, the engine follows and reports an '
        'automatic advance', () async {
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      remote.advance();
      expect(engine.snapshot.index, 1);
      expect(engine.position, Duration.zero);
      await pumpEventQueue();
      expect(advances, [1]);
      // And the one after is sent near its end.
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      expect(remote.appended.last.url, url('e2'));
    });

    test('the last song ends the queue (repeat off)', () async {
      await engine.seek(Duration.zero, index: 4);
      remote.playing();
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      expect(remote.appended, isEmpty);
      remote.finish();
      expect(engine.snapshot.processing, EngineProcessing.completed);
      expect(engine.snapshot.playing, isFalse);
    });

    test('repeat all wraps to the first song', () async {
      await engine.setRepeat(EngineRepeat.all);
      await engine.seek(Duration.zero, index: 4);
      remote.playing();
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      expect(remote.appended.single.url, url('e0'));
    });

    test('repeat one is the receiver\'s own: nothing is sent after', () async {
      await engine.setRepeat(EngineRepeat.one);
      expect(remote.loadedRepeatOne, isTrue);
      remote.playing();
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      expect(remote.appended, isEmpty);
    });

    test('a next song not sent in time is loaded when the song ends', () async {
      remote.finish();
      await pumpEventQueue();
      expect(remote.calls.last, 'load');
      expect(remote.loaded.single.url, url('e1'));
      expect(engine.snapshot.index, 1);
      expect(advances, [1]);
    });

    test(
      'the receiver failing on a song is an engine error at its index',
      () async {
        remote.fail();
        await pumpEventQueue();
        expect(errors.single, isA<PlaybackEngineException>());
        expect((errors.single as PlaybackEngineException).index, 0);
      },
    );
  });

  group('songs the receiver cannot play', () {
    test('passed over and reported when playback reaches them', () async {
      server.notCastable.addAll([song(2), song(3)]);
      await engine.setSources(five, index: 0);
      await engine.play();
      remote.playing();
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      expect(remote.appended.single.url, url('e3'));
      expect(skipped, isEmpty, reason: 'not reached yet');
      remote.advance();
      expect(engine.snapshot.index, 3);
      await pumpEventQueue();
      expect(skipped, [(index: 1, skipped: true), (index: 2, skipped: true)]);
    });

    test('a start on one goes to the next castable song', () async {
      server.notCastable.add(song(1));
      await engine.setSources(
        five,
        index: 0,
        position: const Duration(seconds: 9),
      );
      expect(engine.snapshot.index, 1);
      expect(remote.loadedAt, Duration.zero);
      await pumpEventQueue();
      expect(skipped, [(index: 0, skipped: true)]);
    });

    test(
      'nothing castable left: reported as stopped, receiver stopped',
      () async {
        server.notCastable.addAll([song(4), song(5)]);
        await engine.setSources(five, index: 3);
        await pumpEventQueue();
        expect(skipped, [
          (index: 3, skipped: false),
          (index: 4, skipped: false),
        ]);
        expect(remote.calls, ['stop']);
        expect(engine.snapshot.playing, isFalse);
      },
    );

    test('more than one batch ahead is still found', () async {
      final many = [for (var n = 1; n <= 20; n++) song(n)];
      server.notCastable.addAll(many.take(12));
      await engine.setSources(many, index: 0);
      expect(engine.snapshot.index, 12);
      await pumpEventQueue();
      expect(skipped, hasLength(12));
    });
  });

  group('queue edits', () {
    setUp(() async {
      await engine.setSources(five, index: 1);
      await engine.play();
      remote.playing();
      remote.at(const Duration(minutes: 1));
      remote.calls.clear();
    });

    test('before the next song is sent, edits send nothing; the current '
        'song keeps its place', () async {
      await engine.insertSources(0, [song(9)]);
      expect(engine.snapshot.index, 2);
      await engine.removeSources(4, 5);
      await engine.moveSource(4, 3);
      expect(remote.calls, isEmpty);
      expect(engine.snapshot.index, 2);
    });

    test('after it was sent, an edit that changes it loads the receiver '
        'again at the current position', () async {
      remote.at(const Duration(minutes: 2, seconds: 50));
      await pumpEventQueue();
      expect(remote.appended.single.url, url('e2'));
      remote.calls.clear();

      await engine.insertSources(4, [song(9)]);
      expect(remote.calls, isEmpty, reason: 'next unchanged');

      await engine.insertSources(2, [song(8)]);
      expect(remote.calls, ['load']);
      expect(remote.loaded.single.url, url('e1'));
      expect(remote.loadedPlaying, isTrue);
      expect(remote.loadedAt, const Duration(minutes: 2, seconds: 50));
      // The new next is sent near the end again.
      remote.playing();
      remote.at(const Duration(minutes: 2, seconds: 55));
      await pumpEventQueue();
      expect(server.served.map((e) => e.source), contains(song(8)));
    });

    test('shuffle on makes a new order starting at the current song', () async {
      await engine.setShuffle(true);
      expect(engine.playOrder.first, 1);
      await engine.setShuffle(false);
      expect(engine.playOrder, [0, 1, 2, 3, 4]);
    });

    test('setPlayOrder ignores a list that is not an order', () async {
      await engine.setShuffle(true);
      final before = engine.playOrder;
      await engine.setPlayOrder([0, 0, 1, 2, 3]);
      expect(engine.playOrder, before);
      await engine.setPlayOrder([4, 3, 2, 1, 0]);
      expect(engine.playOrder, [4, 3, 2, 1, 0]);
    });
  });

  test('dispose stops listening and leaves the receiver alone', () async {
    await engine.setSources(five);
    remote.calls.clear();
    await engine.dispose();
    remote.playing();
    remote.at(const Duration(minutes: 3));
    await pumpEventQueue();
    expect(remote.calls, isEmpty);
    expect(snapshots.last.playing, isFalse);
  });

  test('statuses about a song from before the last load are ignored', () async {
    await engine.setSources(five, index: 0);
    final old = remote.current;
    await engine.seek(Duration.zero, index: 2);
    remote.paused(old);
    remote.playing(old);
    expect(engine.snapshot.index, 2);
    expect(engine.snapshot.processing, EngineProcessing.loading);
  });
}
