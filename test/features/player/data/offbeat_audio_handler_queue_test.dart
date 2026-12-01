// WI-025 AC1: every queue operation (play next, add to queue, move, remove,
// clear), with shuffle off and on, on the real handler over the fake
// engine. Edits never break playback: no new playlist, no stop, no seek.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_failure.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';
import 'package:offbeat_music/features/player/domain/transport_rules.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

Uri uriOf(int n) => Uri.parse('content://media/external/audio/media/$n');

/// Fictional queue item n (no real music).
MediaItem item(int n) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  duration: const Duration(minutes: 3),
  extras: {OffbeatMediaItems.uriKey: uriOf(n).toString()},
);

List<MediaItem> songs(Iterable<int> ns) => [for (final n in ns) item(n)];

void main() {
  late FakePlaybackEngine engine;
  late FakeSourceAvailability availability;
  late FakeTimers timers;
  late OffbeatAudioHandler handler;
  late List<PlaybackFailure> failures;

  setUp(() {
    engine = FakePlaybackEngine();
    availability = FakeSourceAvailability();
    timers = FakeTimers();
    handler = OffbeatAudioHandler(
      engine,
      availability,
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
      timer: timers.start,
    );
    failures = [];
    handler.failures.listen(failures.add);
  });

  tearDown(() async {
    if (!engine.disposed) await handler.dispose();
  });

  /// Plays songs 1…[count] from queue index [start] (optionally shuffled)
  /// and forgets the calls so far.
  Future<void> playing({
    int count = 4,
    int start = 1,
    bool shuffle = false,
  }) async {
    await handler.setQueue(
      songs([for (var n = 1; n <= count; n++) n]),
      startIndex: start,
    );
    if (shuffle) {
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
    }
    await handler.play();
    await pumpEventQueue();
    engine.calls.clear();
    availability.checks.clear();
  }

  /// Song numbers of the queue, in queue order.
  List<int> queue() => [
    for (final i in handler.queue.value) int.parse(i.id.substring(3)),
  ];

  /// Song numbers in play order.
  List<int> played() => [
    for (final i in handler.playOrder)
      int.parse(handler.queue.value[i].id.substring(3)),
  ];

  /// Song numbers in the Up Next list.
  List<int> upNext() {
    final state = handler.playbackState.value;
    return [
      for (final i in TransportRules.upNextIn(
        handler.playOrder,
        state.queueIndex!,
        wrap: state.repeatMode == AudioServiceRepeatMode.all,
      ))
        int.parse(handler.queue.value[i].id.substring(3)),
    ];
  }

  String? current() => handler.mediaItem.value?.id;

  /// Playback went on: still playing the same item, and the engine was not
  /// given a new playlist, stopped or moved.
  void wentOn(String id) {
    expect(current(), id);
    expect(handler.playbackState.value.playing, isTrue);
    expect(
      handler.playbackState.value.queueIndex,
      handler.queue.value.indexWhere((i) => i.id == id),
    );
    for (final call in engine.calls) {
      expect(
        call,
        isNot(
          anyOf(startsWith('setSources'), 'stop', 'pause', startsWith('seek')),
        ),
      );
    }
  }

  group('play next', () {
    test(
      'shuffle off: right after the current item, in the given order',
      () async {
        await playing();
        await handler.playNext(songs([5, 6]));

        expect(queue(), [1, 2, 5, 6, 3, 4]);
        expect(upNext(), [5, 6, 3, 4]);
        expect(engine.calls, ['insertSources(2, 2)']);
        wentOn('ms:2');

        await handler.skipToNext();
        expect(current(), 'ms:5');
      },
    );

    test('shuffle on: right after the current item in the shuffled order; '
        'the rest of the order kept', () async {
      await playing(shuffle: true);
      expect(played(), [2, 4, 3, 1], reason: "the fake's shuffle");

      await handler.playNext(songs([5, 6]));

      expect(queue(), [1, 2, 5, 6, 3, 4]);
      expect(played(), [2, 5, 6, 4, 3, 1]);
      expect(upNext(), [5, 6, 4, 3, 1]);
      expect(engine.calls.single, startsWith('insertSources(2, 2, order:'));
      wentOn('ms:2');
    });

    test('on an empty queue: becomes the queue, paused at its start', () async {
      await handler.playNext(songs([7, 8]));
      expect(queue(), [7, 8]);
      expect(current(), 'ms:7');
      expect(handler.playbackState.value.playing, isFalse);
    });

    test(
      'an item whose file cannot be opened is left out and reported',
      () async {
        await playing();
        availability.missing = {uriOf(6)};
        await handler.playNext(songs([5, 6, 7]));
        await pumpEventQueue();

        expect(queue(), [1, 2, 5, 7, 3, 4]);
        final failure = failures.single;
        expect(failure.index, 1, reason: 'index in the list given');
        expect(failure.item.id, 'ms:6');
        expect(failure.cause, PlaybackFailureCause.notOpenable);
        expect(failure.skipped, isTrue);
        wentOn('ms:2');
      },
    );

    test('an item without a URI is refused before anything changes', () async {
      await playing();
      await expectLater(
        handler.playNext([const MediaItem(id: 'ms:9', title: 'No URI')]),
        throwsArgumentError,
      );
      expect(queue(), [1, 2, 3, 4]);
      expect(engine.calls, isEmpty);
    });
  });

  group('add to queue', () {
    test('shuffle off: at the end of the queue', () async {
      await playing();
      await handler.addToQueue(songs([5]));
      expect(queue(), [1, 2, 3, 4, 5]);
      expect(upNext(), [3, 4, 5]);
      expect(engine.calls, ['insertSources(4, 1)']);
      wentOn('ms:2');
    });

    test('shuffle on: at the end of the play order', () async {
      await playing(shuffle: true);
      await handler.addToQueue(songs([5, 6]));
      expect(queue(), [1, 2, 3, 4, 5, 6]);
      expect(played(), [2, 4, 3, 1, 5, 6]);
      wentOn('ms:2');
    });

    test('everything unplayable: nothing added, each reported', () async {
      await playing();
      availability.missing = {uriOf(5), uriOf(6)};
      await handler.addToQueue(songs([5, 6]));
      await pumpEventQueue();
      expect(queue(), [1, 2, 3, 4]);
      expect([for (final f in failures) f.index], [0, 1]);
      expect(engine.calls, isEmpty);
    });
  });

  group('move in Up Next', () {
    test(
      'shuffle off: the queue order changes, the current item stays',
      () async {
        await playing(count: 5, start: 0);
        expect(upNext(), [2, 3, 4, 5]);

        await handler.moveUpNext(0, 2);

        expect(queue(), [1, 3, 4, 2, 5]);
        expect(upNext(), [3, 4, 2, 5]);
        expect(engine.calls, ['moveSource(1, 3)']);
        wentOn('ms:1');

        await handler.moveUpNext(3, 0);
        expect(upNext(), [5, 3, 4, 2]);
      },
    );

    test('shuffle off, repeat all: a move across the wrap is one move in '
        'the queue', () async {
      await playing(count: 5, start: 2);
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      engine.calls.clear();
      expect(upNext(), [4, 5, 1, 2]);

      await handler.moveUpNext(0, 3); // song 4 to the end of Up Next

      expect(upNext(), [5, 1, 2, 4]);
      expect(queue(), [1, 2, 4, 3, 5]);
      expect(engine.calls, ['moveSource(3, 2)']);
      wentOn('ms:3');
    });

    test('shuffle on: only the play order changes', () async {
      await playing(shuffle: true);
      expect(upNext(), [4, 3, 1]);

      await handler.moveUpNext(2, 0);

      expect(upNext(), [1, 4, 3]);
      expect(queue(), [1, 2, 3, 4], reason: 'queue order kept');
      expect(engine.calls, ['setPlayOrder([1, 0, 3, 2])']);
      wentOn('ms:2');
    });

    test('shuffle on, repeat all: the wrapped part moves too', () async {
      await playing(shuffle: true);
      await handler.skipToNext(); // song 4
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      engine.calls.clear();
      expect(upNext(), [3, 1, 2]);

      await handler.moveUpNext(2, 0);
      expect(upNext(), [2, 3, 1]);
      expect(queue(), [1, 2, 3, 4]);
      wentOn('ms:4');
    });

    test('positions outside Up Next are refused', () async {
      await playing();
      expect(() => handler.moveUpNext(0, 2), throwsRangeError);
      expect(() => handler.moveUpNext(-1, 0), throwsRangeError);
      await handler.moveUpNext(1, 1);
      expect(queue(), [1, 2, 3, 4]);
      expect(engine.calls, isEmpty);
    });
  });

  group('remove', () {
    test('shuffle off: after or before the current item', () async {
      await playing();
      await handler.removeQueueItemAt(3);
      expect(queue(), [1, 2, 3]);
      await handler.removeQueueItemAt(0);
      expect(queue(), [2, 3]);
      expect(engine.calls, ['removeSources(3, 4)', 'removeSources(0, 1)']);
      wentOn('ms:2');
      expect(handler.playbackState.value.queueIndex, 0);
    });

    test('shuffle on: the shuffled order of the others is kept', () async {
      await playing(shuffle: true);
      await handler.removeQueueItemAt(2); // song 3
      expect(queue(), [1, 2, 4]);
      expect(played(), [2, 4, 1]);
      wentOn('ms:2');
    });

    test(
      'the current item and indices outside the queue are refused',
      () async {
        await playing();
        expect(() => handler.removeQueueItemAt(1), throwsArgumentError);
        expect(() => handler.removeQueueItemAt(4), throwsRangeError);
        expect(queue(), [1, 2, 3, 4]);
      },
    );

    test(
      'the notification never shows another item while indices move',
      () async {
        await playing();
        final shown = <String?>[];
        handler.mediaItem.listen((i) => shown.add(i?.id));
        await pumpEventQueue();
        shown.clear();

        await handler.removeQueueItemAt(0);
        await pumpEventQueue();

        expect(shown, isEmpty, reason: 'the same item throughout');
        expect(current(), 'ms:2');
      },
    );
  });

  group('clear Up Next', () {
    for (final shuffle in [false, true]) {
      test(
        'keeps only the current item (shuffle ${shuffle ? 'on' : 'off'})',
        () async {
          await playing(shuffle: shuffle);
          await handler.clearUpNext();
          expect(queue(), [2]);
          expect(handler.playOrder, [0]);
          expect(upNext(), isEmpty);
          wentOn('ms:2');
        },
      );
    }

    test('nothing to clear: no engine call', () async {
      await handler.clearUpNext();
      await playing(count: 1, start: 0);
      await handler.clearUpNext();
      expect(engine.calls, isEmpty);
    });
  });

  group('one change at a time', () {
    test('an edit asked while a new queue is checked applies to the new '
        'queue', () async {
      await playing();
      availability.hold = Completer<void>();

      final setting = handler.setQueue(songs([7, 8]));
      final adding = handler.addToQueue(songs([9]));
      availability.hold!.complete();
      await Future.wait([setting, adding]);

      expect(queue(), [7, 8, 9]);
    });

    test('edits asked for one after another apply in turn: the engine and '
        'the queue end up the same', () async {
      await playing();
      engine.editGate = Completer<void>();

      final adding = handler.addToQueue(songs([5]));
      final removing = handler.removeQueueItemAt(3); // song 4
      await pumpEventQueue();
      engine.editGate!.complete();
      await Future.wait([adding, removing]);

      expect(queue(), [1, 2, 3, 5]);
      expect(engine.sources, [uriOf(1), uriOf(2), uriOf(3), uriOf(5)]);
      expect(engine.calls, ['insertSources(4, 1)', 'removeSources(3, 4)']);
    });

    test('a stall check that was running leaves an edited queue alone and '
        'looks again', () async {
      await playing();
      availability
        ..missing = {uriOf(2)}
        ..hold = Completer<void>();
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.buffering,
          index: 1,
        ),
      );
      await timers.elapse(OffbeatAudioHandler.defaultStallLimit);
      expect(availability.checks, hasLength(1), reason: 'check running');

      final removing = handler.removeQueueItemAt(3);
      availability.hold!.complete();
      availability.hold = null;
      await removing;
      await pumpEventQueue();
      expect(queue(), [1, 2, 3], reason: 'no rebuild from the old check');
      expect(engine.calls.where((c) => c == 'stop'), isEmpty);

      await timers.elapse(OffbeatAudioHandler.defaultStallLimit);
      expect(queue(), [1, 3], reason: 'the next check rebuilds');
      expect(failures.single.item.id, 'ms:2');
    });
  });

  group('a queue with a play order to restore', () {
    test('shuffle on: the given order is used', () async {
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await handler.setQueue(
        songs([1, 2, 3, 4]),
        startIndex: 2,
        playOrder: const [3, 0, 2, 1],
      );
      expect(handler.playOrder, [3, 0, 2, 1]);
      expect(upNext(), [2]);
    });

    test('items left out are left out of the order too', () async {
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      availability.missing = {uriOf(1)};
      await handler.setQueue(
        songs([1, 2, 3, 4]),
        startIndex: 2,
        playOrder: const [3, 0, 2, 1],
      );
      expect(played(), [4, 3, 2]);
    });

    test('shuffle off, or an order that is not one: ignored', () async {
      await handler.setQueue(songs([1, 2, 3]), playOrder: const [2, 1, 0]);
      expect(handler.playOrder, [0, 1, 2]);

      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await handler.setQueue(
        songs([1, 2, 3]),
        startIndex: 1,
        playOrder: const [0, 0, 1],
      );
      expect(handler.playOrder.first, 1, reason: 'a new shuffle from start');
    });
  });

  group('where the queue was started from (WI-055)', () {
    const playlist = PlaylistPlaySource(4);
    final album = AlbumPlaySource(MediaId.mediaStore(104));

    test('a new queue sets it, published before the queue', () async {
      expect(handler.queueSource, PlaySource.other, reason: 'at start');
      final seen = <PlaySource>[];
      final subscription = handler.queue.listen(
        (_) => seen.add(handler.queueSource),
      );
      addTearDown(subscription.cancel);

      await handler.setQueue(songs([1, 2]), source: playlist);
      expect(handler.queueSource, playlist);
      await handler.setQueue(songs([3]), source: album);
      expect(handler.queueSource, album);
      await handler.setQueue(songs([4]));
      expect(handler.queueSource, PlaySource.other, reason: 'the default');
      await pumpEventQueue();
      expect(seen, [PlaySource.other, playlist, album, PlaySource.other]);
    });

    test('edits, shuffle and repeat keep it', () async {
      await handler.setQueue(songs([1, 2, 3, 4]), source: playlist);
      await handler.play();
      await handler.playNext(songs([5]));
      await handler.addToQueue(songs([6]));
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      await handler.moveUpNext(0, 1);
      await handler.removeQueueItemAt(handler.queue.value.length - 1);
      await handler.skipToNext();
      await handler.clearUpNext();
      await handler.setShuffleMode(AudioServiceShuffleMode.none);
      expect(handler.queueSource, playlist);
    });

    test('updateQueue (the media session) and play next into an empty '
        'queue start a queue from other', () async {
      await handler.setQueue(songs([1]), source: playlist);
      await handler.updateQueue(songs([2]));
      expect(handler.queueSource, PlaySource.other);

      await handler.setQueue(const [], source: album);
      expect(handler.queueSource, album);
      await handler.playNext(songs([3]));
      expect(queue(), [3]);
      expect(handler.queueSource, PlaySource.other);
    });

    test('a queue with no playable item keeps the source given', () async {
      availability.missing = {uriOf(1)};
      await handler.setQueue(songs([1]), source: playlist);
      expect(handler.queue.value, isEmpty);
      expect(handler.queueSource, playlist);
    });
  });
}
