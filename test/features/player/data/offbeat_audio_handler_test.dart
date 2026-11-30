import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_failure.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';

Uri uriOf(int n) => Uri.parse('content://media/external/audio/$n');

/// Fictional queue items (no real music).
MediaItem item(int n) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Test Artist',
  album: 'Test Album',
  duration: const Duration(minutes: 3),
  extras: {OffbeatMediaItems.uriKey: 'content://media/external/audio/$n'},
);

const zero = Duration.zero;

void main() {
  late FakePlaybackEngine engine;
  late FakeSourceAvailability availability;
  late FakeAudioFocus focus;
  late FakeInterruptionPreferences preferences;
  late OffbeatAudioHandler handler;
  final items = [item(1), item(2), item(3)];

  setUp(() {
    engine = FakePlaybackEngine();
    availability = FakeSourceAvailability();
    focus = FakeAudioFocus();
    preferences = FakeInterruptionPreferences();
    handler = OffbeatAudioHandler(
      engine,
      availability,
      focus: focus,
      preferences: preferences,
    );
  });

  tearDown(() async {
    if (!engine.disposed) await handler.dispose();
  });

  Future<void> loadQueue() async {
    await handler.updateQueue(items);
    engine.calls.clear();
  }

  group('starting state', () {
    test('nothing loaded: idle, no item, play does nothing', () async {
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
      expect(handler.playbackState.value.playing, isFalse);
      expect(handler.mediaItem.value, isNull);
      expect(handler.queue.value, isEmpty);

      await handler.play();
      await handler.seek(const Duration(seconds: 10));
      await handler.skipToNext();
      await handler.skipToPrevious();
      expect(engine.calls, isEmpty);
    });
  });

  group('updateQueue', () {
    test(
      'loads the URIs in order and stops at the first item, paused',
      () async {
        await handler.updateQueue(items);

        expect(engine.calls, ['setSources(3, index: 0)']);
        expect(engine.sources, [
          for (var n = 1; n <= 3; n++)
            Uri.parse('content://media/external/audio/$n'),
        ]);
        expect(handler.queue.value, items);
        expect(handler.mediaItem.value, items[0]);
        final state = handler.playbackState.value;
        expect(state.processingState, AudioProcessingState.ready);
        expect(state.playing, isFalse);
        expect(state.queueIndex, 0);
      },
    );

    test('an item without a URI is refused and nothing changes', () async {
      await loadQueue();
      const broken = MediaItem(id: 'ms:9', title: 'No file');

      expect(() => handler.updateQueue([item(4), broken]), throwsArgumentError);
      expect(engine.calls, isEmpty);
      expect(handler.queue.value, items);
      expect(handler.mediaItem.value, items[0]);
    });

    test('an empty queue clears the current item', () async {
      await loadQueue();
      await handler.updateQueue(const []);

      expect(handler.queue.value, isEmpty);
      expect(handler.mediaItem.value, isNull);
      expect(handler.playbackState.value.queueIndex, isNull);
    });
  });

  group('play and pause', () {
    test('play starts and shows pause; pause stops and shows play', () async {
      await loadQueue();

      await handler.play();
      var state = handler.playbackState.value;
      expect(engine.calls, ['play']);
      expect(state.playing, isTrue);
      expect(state.controls, [
        MediaControl.skipToPrevious,
        MediaControl.pause,
        MediaControl.skipToNext,
      ]);

      await handler.pause();
      state = handler.playbackState.value;
      expect(engine.calls, ['play', 'pause']);
      expect(state.playing, isFalse);
      expect(state.controls, [
        MediaControl.skipToPrevious,
        MediaControl.play,
        MediaControl.skipToNext,
      ]);
    });

    test('the notification shows all three controls when compact', () async {
      await loadQueue();
      final state = handler.playbackState.value;
      expect(state.androidCompactActionIndices, [0, 1, 2]);
      expect(state.systemActions, contains(MediaAction.seek));
    });

    test('stop stops the engine and reports idle', () async {
      await loadQueue();
      await handler.play();
      await handler.stop();

      expect(engine.calls, ['play', 'stop']);
      final state = handler.playbackState.value;
      expect(state.processingState, AudioProcessingState.idle);
      expect(state.playing, isFalse);
    });
  });

  group('seek', () {
    test('moves within the current item and publishes the position', () async {
      await loadQueue();
      await handler.seek(const Duration(seconds: 42));

      expect(engine.calls, [
        'seek(${const Duration(seconds: 42)}, index: null)',
      ]);
      expect(
        handler.playbackState.value.updatePosition,
        const Duration(seconds: 42),
      );
      expect(handler.playbackState.value.queueIndex, 0);
    });

    test('is kept between zero and the item length', () async {
      await loadQueue();
      await handler.seek(const Duration(seconds: -5));
      await handler.seek(const Duration(minutes: 10));

      expect(engine.calls, [
        'seek($zero, index: null)',
        'seek(${engine.itemLength}, index: null)',
      ]);
    });

    test('keeps playing', () async {
      await loadQueue();
      await handler.play();
      await handler.seek(const Duration(seconds: 30));
      expect(handler.playbackState.value.playing, isTrue);
    });
  });

  group('skip next', () {
    test('goes to the start of the next item and keeps playing', () async {
      await loadQueue();
      await handler.play();
      engine.position = const Duration(seconds: 50);

      await handler.skipToNext();

      expect(engine.calls, ['play', 'seek($zero, index: 1)']);
      expect(handler.mediaItem.value, items[1]);
      expect(handler.playbackState.value.queueIndex, 1);
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.playbackState.value.updatePosition, zero);
    });

    test('does nothing on the last item', () async {
      await loadQueue();
      await handler.skipToQueueItem(2);
      engine.calls.clear();

      await handler.skipToNext();

      expect(engine.calls, isEmpty);
      expect(handler.mediaItem.value, items[2]);
    });

    test('follows the play order, not the queue order', () async {
      await loadQueue();
      engine.order = [2, 0, 1];
      await handler.skipToQueueItem(2);
      engine.calls.clear();

      await handler.skipToNext();
      expect(engine.calls, ['seek($zero, index: 0)']);
      await handler.skipToNext();
      expect(engine.calls.last, 'seek($zero, index: 1)');
      engine.calls.clear();
      await handler.skipToNext();
      expect(engine.calls, isEmpty, reason: 'item 1 is last in play order');
    });
  });

  group('skip previous (restarts after 3 s)', () {
    Future<void> atSecondItem(Duration position) async {
      await loadQueue();
      await handler.skipToQueueItem(1);
      engine.position = position;
      engine.calls.clear();
    }

    test('more than 3 s in: restarts the current item', () async {
      await atSecondItem(const Duration(seconds: 3, milliseconds: 1));
      await handler.skipToPrevious();

      expect(engine.calls, ['seek($zero, index: null)']);
      expect(handler.mediaItem.value, items[1]);
    });

    test('well into the item: restarts it', () async {
      await atSecondItem(const Duration(minutes: 2));
      await handler.skipToPrevious();
      expect(engine.calls, ['seek($zero, index: null)']);
    });

    test('exactly 3 s in: goes to the item before', () async {
      await atSecondItem(const Duration(seconds: 3));
      await handler.skipToPrevious();

      expect(engine.calls, ['seek($zero, index: 0)']);
      expect(handler.mediaItem.value, items[0]);
    });

    test(
      'in the first 3 s: goes to the item before and keeps playing',
      () async {
        await atSecondItem(const Duration(seconds: 1));
        await handler.play();
        engine.calls.clear();

        await handler.skipToPrevious();

        expect(engine.calls, ['seek($zero, index: 0)']);
        expect(handler.playbackState.value.playing, isTrue);
      },
    );

    test('on the first item in the first 3 s: restarts it', () async {
      await loadQueue();
      engine.position = const Duration(seconds: 2);

      await handler.skipToPrevious();

      expect(engine.calls, ['seek($zero, index: 0)']);
      expect(handler.mediaItem.value, items[0]);
    });

    test('follows the play order, not the queue order', () async {
      await loadQueue();
      engine.order = [2, 0, 1];
      await handler.skipToQueueItem(0);
      engine.position = const Duration(seconds: 1);
      engine.calls.clear();

      await handler.skipToPrevious();
      expect(engine.calls, ['seek($zero, index: 2)']);
    });
  });

  group('skip to a queue item and play from an index', () {
    test(
      'skipToQueueItem goes to the start of the item, still paused',
      () async {
        await loadQueue();
        engine.position = const Duration(seconds: 70);

        await handler.skipToQueueItem(2);

        expect(engine.calls, ['seek($zero, index: 2)']);
        expect(handler.mediaItem.value, items[2]);
        expect(handler.playbackState.value.playing, isFalse);
      },
    );

    test('playFromIndex goes to the start of the item and plays', () async {
      await loadQueue();

      await handler.playFromIndex(1);

      expect(engine.calls, ['seek($zero, index: 1)', 'play']);
      expect(handler.mediaItem.value, items[1]);
      expect(handler.playbackState.value.queueIndex, 1);
      expect(handler.playbackState.value.playing, isTrue);
    });

    test('an index outside the queue is refused and nothing moves', () async {
      await loadQueue();

      expect(() => handler.skipToQueueItem(3), throwsRangeError);
      expect(() => handler.skipToQueueItem(-1), throwsRangeError);
      expect(() => handler.playFromIndex(3), throwsRangeError);
      expect(engine.calls, isEmpty);
      expect(handler.mediaItem.value, items[0]);
    });
  });

  group('setQueue', () {
    test('stops at the start item and position, paused', () async {
      await handler.setQueue(
        items,
        startIndex: 2,
        startPosition: const Duration(seconds: 25),
      );

      expect(engine.calls, ['setSources(3, index: 2)']);
      expect(engine.position, const Duration(seconds: 25));
      expect(handler.queue.value, items);
      expect(handler.mediaItem.value, items[2]);
      final state = handler.playbackState.value;
      expect(state.queueIndex, 2);
      expect(state.playing, isFalse);
      expect(state.updatePosition, const Duration(seconds: 25));
    });

    test('a negative start position starts at zero', () async {
      await handler.setQueue(items, startPosition: const Duration(seconds: -3));
      expect(engine.position, zero);
    });

    test(
      'a start index outside the queue is refused and nothing changes',
      () async {
        await loadQueue();

        expect(() => handler.setQueue(items, startIndex: 3), throwsRangeError);
        expect(() => handler.setQueue(items, startIndex: -1), throwsRangeError);
        expect(
          () => handler.setQueue(const [], startIndex: 1),
          throwsRangeError,
        );
        expect(engine.calls, isEmpty);
        expect(handler.queue.value, items);
      },
    );

    test(
      'replacing the queue while playing stops at the new start, paused',
      () async {
        await loadQueue();
        await handler.play();

        await handler.setQueue([item(7), item(8)], startIndex: 1);

        expect(handler.playbackState.value.playing, isFalse);
        expect(handler.mediaItem.value, item(8));
      },
    );
  });

  group('play after the end of the queue', () {
    test('plays again from the first item in play order', () async {
      await loadQueue();
      engine.push(
        EngineSnapshot(processing: EngineProcessing.completed, index: 2),
      );
      engine.calls.clear();

      await handler.play();

      expect(engine.calls, ['seek($zero, index: 0)', 'play']);
      expect(handler.mediaItem.value, items[0]);
    });

    test(
      'with shuffle on, from the first item of the shuffled order',
      () async {
        await loadQueue();
        engine.order = [1, 2, 0];
        engine.push(
          EngineSnapshot(processing: EngineProcessing.completed, index: 0),
        );
        engine.calls.clear();

        await handler.play();
        expect(engine.calls, ['seek($zero, index: 1)', 'play']);
      },
    );

    test('anywhere else, play only resumes', () async {
      await loadQueue();
      await handler.skipToQueueItem(1);
      engine.calls.clear();

      await handler.play();
      expect(engine.calls, ['play']);
    });
  });

  group('repeat', () {
    test('off, all and one reach the engine and the published state', () async {
      await loadQueue();
      const expected = {
        AudioServiceRepeatMode.all: ('all', AudioServiceRepeatMode.all),
        AudioServiceRepeatMode.one: ('one', AudioServiceRepeatMode.one),
        AudioServiceRepeatMode.group: ('all', AudioServiceRepeatMode.all),
        AudioServiceRepeatMode.none: ('off', AudioServiceRepeatMode.none),
      };
      for (final MapEntry(key: mode, value: (engineMode, published))
          in expected.entries) {
        await handler.setRepeatMode(mode);
        expect(engine.calls.last, 'setRepeat($engineMode)');
        expect(handler.playbackState.value.repeatMode, published);
      }
    });

    test('the mode is kept in every later state', () async {
      await loadQueue();
      await handler.setRepeatMode(AudioServiceRepeatMode.one);
      await handler.play();
      await handler.skipToNext();
      expect(
        handler.playbackState.value.repeatMode,
        AudioServiceRepeatMode.one,
      );
    });

    test('all: skip next on the last item goes to the first', () async {
      await loadQueue();
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      await handler.skipToQueueItem(2);
      engine.calls.clear();

      await handler.skipToNext();

      expect(engine.calls, ['seek($zero, index: 0)']);
      expect(handler.mediaItem.value, items[0]);
    });

    test('all: skip previous on the first item goes to the last', () async {
      await loadQueue();
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      engine.position = const Duration(seconds: 1);
      engine.calls.clear();

      await handler.skipToPrevious();
      expect(engine.calls, ['seek($zero, index: 2)']);
    });

    test('all: more than 3 s in, skip previous still restarts', () async {
      await loadQueue();
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      engine.position = const Duration(seconds: 10);
      engine.calls.clear();

      await handler.skipToPrevious();
      expect(engine.calls, ['seek($zero, index: null)']);
    });

    test('all: wraps around the shuffled order', () async {
      await loadQueue();
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      engine.order = [2, 0, 1];
      await handler.skipToQueueItem(1);
      engine.calls.clear();

      await handler.skipToNext();
      expect(engine.calls, ['seek($zero, index: 2)']);
    });

    test(
      'one: skips move to the next and previous items, without wrapping',
      () async {
        await loadQueue();
        await handler.setRepeatMode(AudioServiceRepeatMode.one);
        engine.position = const Duration(seconds: 1);
        engine.calls.clear();

        await handler.skipToNext();
        expect(engine.calls, ['seek($zero, index: 1)']);
        await handler.skipToPrevious();
        expect(engine.calls.last, 'seek($zero, index: 0)');

        await handler.skipToQueueItem(2);
        engine.calls.clear();
        await handler.skipToNext();
        expect(engine.calls, isEmpty, reason: 'no wrap on the last item');
        await handler.skipToQueueItem(0);
        engine.calls.clear();
        await handler.skipToPrevious();
        expect(engine.calls, ['seek($zero, index: 0)'], reason: 'restarts');
      },
    );
  });

  group('shuffle', () {
    final four = [item(1), item(2), item(3), item(4)];

    test('on and off reach the engine and the published state', () async {
      await handler.setQueue(four);

      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      expect(engine.calls.last, 'setShuffle(true)');
      expect(
        handler.playbackState.value.shuffleMode,
        AudioServiceShuffleMode.all,
      );

      await handler.setShuffleMode(AudioServiceShuffleMode.none);
      expect(engine.calls.last, 'setShuffle(false)');
      expect(
        handler.playbackState.value.shuffleMode,
        AudioServiceShuffleMode.none,
      );

      await handler.setShuffleMode(AudioServiceShuffleMode.group);
      expect(engine.calls.last, 'setShuffle(true)');
      expect(
        handler.playbackState.value.shuffleMode,
        AudioServiceShuffleMode.all,
      );
    });

    test(
      'turning it on keeps the current item; skips follow the new order',
      () async {
        await handler.setQueue(four, startIndex: 1);
        await handler.play();

        await handler.setShuffleMode(AudioServiceShuffleMode.all);

        expect(handler.mediaItem.value, four[1]);
        expect(handler.playbackState.value.playing, isTrue);
        expect(engine.playOrder, [1, 3, 2, 0]);
        engine.calls.clear();

        final visited = <int>[];
        for (var i = 0; i < 4; i++) {
          await handler.skipToNext();
          visited.add(handler.playbackState.value.queueIndex!);
        }
        expect(visited, [3, 2, 0, 0], reason: 'nothing after the last');
        engine.position = zero;
        await handler.skipToPrevious();
        expect(handler.playbackState.value.queueIndex, 2);
      },
    );

    test(
      'turning it off goes back to queue order from the current item',
      () async {
        await handler.setQueue(four, startIndex: 1);
        await handler.setShuffleMode(AudioServiceShuffleMode.all);
        await handler.skipToNext(); // 3 in the shuffled order
        await handler.setShuffleMode(AudioServiceShuffleMode.none);
        engine.calls.clear();

        expect(handler.mediaItem.value, four[3]);
        await handler.skipToPrevious();
        expect(engine.calls, ['seek($zero, index: 2)']);
      },
    );

    test('stays on for a new queue', () async {
      await handler.setQueue(four);
      await handler.setShuffleMode(AudioServiceShuffleMode.all);

      await handler.setQueue(items, startIndex: 2);

      expect(
        handler.playbackState.value.shuffleMode,
        AudioServiceShuffleMode.all,
      );
      expect(engine.playOrder.first, 2);
    });
  });

  group('gapless', () {
    test('one item runs into the next without a command or a jump', () async {
      final a = item(1).copyWith(duration: const Duration(seconds: 2));
      final b = item(2).copyWith(duration: const Duration(seconds: 2));
      await handler.setQueue([a, b]);
      await handler.play();
      engine.calls.clear();

      // The engine plays on its own, as just_audio does across a playlist
      // boundary: every 10 ms a state, item 0 to its end, then item 1.
      final start = DateTime.utc(2026, 11, 30, 10);
      const step = Duration(milliseconds: 10);
      const length = Duration(seconds: 2);
      final published = <PlaybackState>[];
      final itemsSeen = <MediaItem?>[];
      final stateSub = handler.playbackState.listen(published.add);
      final itemSub = handler.mediaItem.skip(1).listen(itemsSeen.add);
      for (var t = length - step * 20; t < length + step * 20; t += step) {
        final onSecond = t >= length;
        engine.push(
          EngineSnapshot(
            playing: true,
            processing: EngineProcessing.ready,
            index: onSecond ? 1 : 0,
            updatePosition: onSecond ? t - length : t,
            updateTime: start.add(t),
            duration: length,
          ),
        );
      }
      await stateSub.cancel();
      await itemSub.cancel();

      expect(engine.calls, isEmpty, reason: 'the handler only listens');
      expect(itemsSeen, [b], reason: 'the item changes once, at the boundary');
      // Position on one timeline across both items: always one step on.
      final timeline = [
        for (final state in published.skip(1))
          length * state.queueIndex! + state.updatePosition,
      ];
      for (var i = 1; i < timeline.length; i++) {
        expect(timeline[i] - timeline[i - 1], step, reason: 'at state $i');
        expect(
          published[i + 1].updateTime.difference(published[i].updateTime),
          step,
        );
      }
      expect(published.every((s) => s.playing), isTrue);
      expect(
        published.every((s) => s.processingState == AudioProcessingState.ready),
        isTrue,
      );
    });
  });

  group('files that cannot be opened (checked when the queue is set)', () {
    late List<PlaybackFailure> failures;

    setUp(() {
      failures = [];
      handler.failures.listen(failures.add);
    });

    test('every URI is checked, in queue order', () async {
      await handler.setQueue(items);
      await pumpEventQueue();
      expect(availability.checks, [
        [uriOf(1), uriOf(2), uriOf(3)],
      ]);
    });

    test('are left out of the queue and reported', () async {
      availability.missing = {uriOf(2)};

      await handler.setQueue(items);

      await pumpEventQueue();

      expect(engine.calls, ['setSources(2, index: 0)']);
      expect(engine.sources, [uriOf(1), uriOf(3)]);
      expect(handler.queue.value, [items[0], items[2]]);
      expect(failures, hasLength(1));
      final failure = failures.single;
      expect(failure.cause, PlaybackFailureCause.notOpenable);
      expect(failure.index, 1, reason: 'index in the list given');
      expect(failure.item, items[1]);
      expect(failure.skipped, isTrue);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.ready,
      );
    });

    test('the start item keeps its position when it can be opened', () async {
      final four = [item(1), item(2), item(3), item(4)];
      availability.missing = {uriOf(2)};

      await handler.setQueue(
        four,
        startIndex: 3,
        startPosition: const Duration(seconds: 40),
      );

      await pumpEventQueue();

      expect(engine.calls, ['setSources(3, index: 2)']);
      expect(engine.position, const Duration(seconds: 40));
      expect(handler.mediaItem.value, four[3]);
    });

    test('a missing start item: the next playable one, from zero', () async {
      availability.missing = {uriOf(2)};

      await handler.setQueue(
        items,
        startIndex: 1,
        startPosition: const Duration(seconds: 40),
      );

      await pumpEventQueue();

      expect(engine.calls, ['setSources(2, index: 1)']);
      expect(engine.position, zero);
      expect(handler.mediaItem.value, items[2]);
    });

    test('a missing last start item: the first playable one', () async {
      availability.missing = {uriOf(1), uriOf(3)};

      await handler.setQueue(items, startIndex: 2);

      await pumpEventQueue();

      expect(engine.calls, ['setSources(1, index: 0)']);
      expect(handler.mediaItem.value, items[1]);
      expect([for (final f in failures) f.index], [0, 2]);
    });

    test(
      'none can be opened: empty queue, all reported, error state',
      () async {
        availability.missing = {uriOf(1), uriOf(2), uriOf(3)};

        await handler.setQueue(items, startIndex: 1);

        await pumpEventQueue();

        expect(engine.calls, ['setSources(0, index: 0)']);
        expect(handler.queue.value, isEmpty);
        expect(handler.mediaItem.value, isNull);
        expect([for (final f in failures) f.index], [0, 1, 2]);
        expect(failures.every((f) => !f.skipped), isTrue);
        final state = handler.playbackState.value;
        expect(state.processingState, AudioProcessingState.error);
        expect(state.errorMessage, isNotNull);

        await handler.play();
        expect(engine.calls, ['setSources(0, index: 0)'], reason: 'no play');
      },
    );

    test('when the check fails, every item is tried', () async {
      availability.error = StateError('plugin gone');

      await handler.setQueue(items);

      await pumpEventQueue();

      expect(engine.calls, ['setSources(3, index: 0)']);
      expect(failures, isEmpty);
    });

    test('skips work on the playable items', () async {
      final four = [item(1), item(2), item(3), item(4)];
      availability.missing = {uriOf(3)};
      await handler.setQueue(four);
      await pumpEventQueue();
      await handler.play();

      await handler.skipToNext();
      await handler.skipToNext();
      expect(handler.mediaItem.value, four[3]);
      engine.calls.clear();
      await handler.skipToNext();
      expect(engine.calls, isEmpty, reason: 'last playable item');
    });
  });

  group('failures while playing', () {
    late List<PlaybackFailure> failures;

    setUp(() {
      failures = [];
      handler.failures.listen(failures.add);
    });

    test(
      'skip next onto a missing file: reported and skipped, still playing',
      () async {
        engine.missing = {1};
        await loadQueue();
        await handler.play();
        engine.calls.clear();

        await handler.skipToNext();
        await pumpEventQueue();

        expect(engine.calls, [
          'seek($zero, index: 1)',
          'seek($zero, index: 2)',
        ]);
        expect(failures, hasLength(1));
        expect(failures.single.index, 1);
        expect(failures.single.item, items[1]);
        expect(failures.single.cause, PlaybackFailureCause.playbackError);
        expect(failures.single.skipped, isTrue);
        expect(failures.single.message, 'Source error');
        expect(handler.mediaItem.value, items[2]);
        final state = handler.playbackState.value;
        expect(state.playing, isTrue);
        expect(state.processingState, AudioProcessingState.ready);
      },
    );

    test('the engine running into a missing file skips it', () async {
      await loadQueue();
      await handler.play();
      engine.calls.clear();

      engine.push(EngineSnapshot(playing: true, index: 1));
      engine.fail(index: 1, code: 0, message: 'FileNotFound');
      await pumpEventQueue();

      expect(engine.calls, ['seek($zero, index: 2)']);
      expect(failures.single.message, 'FileNotFound');
      expect(handler.mediaItem.value, items[2]);
    });

    test('a missing start item is skipped at load, still paused', () async {
      engine.missing = {0};
      await handler.setQueue(items);
      await pumpEventQueue();

      expect(engine.calls, [
        'setSources(3, index: 0)',
        'seek($zero, index: 1)',
      ]);
      expect(failures.single.index, 0);
      expect(handler.mediaItem.value, items[1]);
      expect(handler.playbackState.value.playing, isFalse);
    });

    test('skips follow the play order', () async {
      engine.missing = {2};
      await loadQueue();
      engine.order = [0, 2, 1];
      engine.calls.clear();

      await handler.skipToNext();
      await pumpEventQueue();

      expect(engine.calls, ['seek($zero, index: 2)', 'seek($zero, index: 1)']);
    });

    test(
      'a missing last item with repeat off: pauses with an error state',
      () async {
        engine.missing = {2};
        await loadQueue();
        await handler.play();

        await handler.skipToQueueItem(2);
        await pumpEventQueue();

        expect(failures.single.skipped, isFalse);
        expect(engine.calls.last, 'pause');
        final state = handler.playbackState.value;
        expect(state.processingState, AudioProcessingState.error);
        expect(state.playing, isFalse);
        expect(state.errorCode, 0);
        expect(state.errorMessage, 'Source error');
      },
    );

    test('a missing last item with repeat all: wraps to the first', () async {
      engine.missing = {2};
      await loadQueue();
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      await handler.play();
      engine.calls.clear();

      await handler.skipToQueueItem(2);
      await pumpEventQueue();

      expect(engine.calls, ['seek($zero, index: 2)', 'seek($zero, index: 0)']);
      expect(failures.single.skipped, isTrue);
      expect(handler.playbackState.value.playing, isTrue);
    });

    test(
      'nothing playable with repeat all: stops after each failed once',
      () async {
        engine.missing = {0, 1, 2};
        await handler.setRepeatMode(AudioServiceRepeatMode.all);
        await handler.setQueue(items);
        await handler.play();
        await pumpEventQueue();

        expect([for (final f in failures) f.index], [0, 1, 2]);
        expect([for (final f in failures) f.skipped], [true, true, false]);
        expect(
          handler.playbackState.value.processingState,
          AudioProcessingState.error,
        );
        expect(handler.playbackState.value.playing, isFalse);
      },
    );

    test('a playable item between failures starts the count again', () async {
      engine.missing = {0, 2};
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      await handler.setQueue(items, startIndex: 1);
      await handler.play();

      for (var round = 0; round < 3; round++) {
        await handler.skipToNext(); // 2 fails, 0 fails, back to 1
        await pumpEventQueue();
      }

      expect(failures, hasLength(6));
      expect(failures.every((f) => f.skipped), isTrue);
      expect(handler.mediaItem.value, items[1]);
      expect(handler.playbackState.value.playing, isTrue);
    });

    test('a second report of the same failure is ignored', () async {
      await loadQueue();
      engine.calls.clear();

      engine.fail(index: 0, code: 0, message: 'Source error');
      engine.fail(index: 0, code: 0, message: 'Source error');
      await pumpEventQueue();

      expect(failures, hasLength(1));
      expect(engine.calls, ['seek($zero, index: 1)']);
    });

    test('play after an error tries again', () async {
      engine.missing = {0};
      await handler.setQueue([item(1)]);
      await pumpEventQueue();
      expect(failures.single.skipped, isFalse);

      engine.missing = {};
      await handler.play();
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.ready,
          index: 0,
        ),
      );

      final state = handler.playbackState.value;
      expect(state.processingState, AudioProcessingState.ready);
      expect(state.errorCode, isNull);
      expect(state.errorMessage, isNull);
    });

    test('an error with nothing loaded is shown as an error state', () async {
      engine.fail(code: 3, message: 'No source');
      await pumpEventQueue();

      expect(failures, isEmpty);
      final state = handler.playbackState.value;
      expect(state.processingState, AudioProcessingState.error);
      expect(state.errorCode, 3);
      expect(state.errorMessage, 'No source');
    });
  });

  group('interruptions', () {
    Future<void> playing() async {
      await loadQueue();
      await handler.play();
      engine.calls.clear();
    }

    bool isPlaying() => handler.playbackState.value.playing;

    test('a call pauses and, when it ends, plays again', () async {
      await playing();

      focus.interrupt(InterruptionKind.pause, begin: true);
      expect(isPlaying(), isFalse);
      focus.interrupt(InterruptionKind.pause, begin: false);

      expect(engine.calls, ['pause', 'play']);
      expect(isPlaying(), isTrue);
    });

    test('"Resume after a call" off: stays paused after the call', () async {
      preferences.resumeAfterCall = false;
      await playing();

      focus.interrupt(InterruptionKind.pause, begin: true);
      focus.interrupt(InterruptionKind.pause, begin: false);

      expect(engine.calls, ['pause']);
      expect(isPlaying(), isFalse);
    });

    test('the setting is read when the call ends', () async {
      await playing();
      focus.interrupt(InterruptionKind.pause, begin: true);
      preferences.resumeAfterCall = false;
      focus.interrupt(InterruptionKind.pause, begin: false);
      expect(isPlaying(), isFalse);
    });

    test('a call while paused does not start playback afterwards', () async {
      await loadQueue();

      focus.interrupt(InterruptionKind.pause, begin: true);
      focus.interrupt(InterruptionKind.pause, begin: false);

      expect(engine.calls, isEmpty);
      expect(isPlaying(), isFalse);
    });

    test('pausing during the call cancels the resume', () async {
      await playing();
      focus.interrupt(InterruptionKind.pause, begin: true);
      await handler.pause();
      focus.interrupt(InterruptionKind.pause, begin: false);
      expect(isPlaying(), isFalse);
    });

    test('stop during the call cancels the resume', () async {
      await playing();
      focus.interrupt(InterruptionKind.pause, begin: true);
      await handler.stop();
      focus.interrupt(InterruptionKind.pause, begin: false);
      expect(engine.calls.where((c) => c == 'play'), isEmpty);
    });

    test('another app taking the audio pauses for good', () async {
      await playing();

      focus.interrupt(InterruptionKind.unknown, begin: true);
      focus.interrupt(InterruptionKind.unknown, begin: false);
      focus.interrupt(InterruptionKind.pause, begin: false);

      expect(engine.calls, ['pause']);
      expect(isPlaying(), isFalse);
    });

    test('a duck request plays quieter until it ends, still playing', () async {
      await playing();

      focus.interrupt(InterruptionKind.duck, begin: true);
      expect(engine.volume, OffbeatAudioHandler.duckedVolume);
      expect(isPlaying(), isTrue);
      focus.interrupt(InterruptionKind.duck, begin: false);

      expect(engine.calls, ['setVolume(0.2)', 'setVolume(1.0)']);
      expect(engine.volume, 1);
    });

    test('unplugging headphones pauses, and nothing resumes it', () async {
      await playing();

      focus.unplug();
      focus.interrupt(InterruptionKind.pause, begin: false);

      expect(engine.calls, ['pause']);
      expect(isPlaying(), isFalse);
    });

    test('unplugging during a call: no resume after the call', () async {
      await playing();
      focus.interrupt(InterruptionKind.pause, begin: true);
      focus.unplug();
      focus.interrupt(InterruptionKind.pause, begin: false);
      expect(isPlaying(), isFalse);
    });

    test('"Pause when headphones disconnect" off: keeps playing', () async {
      preferences.pauseOnHeadphonesDisconnect = false;
      await playing();

      focus.unplug();

      expect(engine.calls, isEmpty);
      expect(isPlaying(), isTrue);
    });

    test('unplugging while paused does nothing', () async {
      await loadQueue();
      focus.unplug();
      expect(engine.calls, isEmpty);
    });
  });

  group('the app swiped away from recent apps', () {
    test('while playing: keeps playing', () async {
      await loadQueue();
      await handler.play();
      engine.calls.clear();

      await handler.onTaskRemoved();

      expect(engine.calls, isEmpty);
      expect(handler.playbackState.value.playing, isTrue);
    });

    test('while paused: stops', () async {
      await loadQueue();

      await handler.onTaskRemoved();

      expect(engine.calls, ['stop']);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
    });
  });

  test('dispose stops listening and releases the engine', () async {
    expect(engine.hasListener, isTrue);
    await handler.dispose();
    expect(engine.hasListener, isFalse);
    expect(focus.hasListener, isFalse);
    expect(engine.disposed, isTrue);
    await expectLater(handler.failures, emitsDone);
  });

  test('an index outside the queue is published as no index', () async {
    await handler.setQueue(const []);
    engine.push(EngineSnapshot(index: 0));

    expect(handler.playbackState.value.queueIndex, isNull);
    expect(handler.mediaItem.value, isNull);
  });

  test('positions and times come from the engine snapshot', () async {
    await loadQueue();
    final at = DateTime.utc(2026, 11, 30, 12);

    engine.push(
      EngineSnapshot(
        playing: true,
        processing: EngineProcessing.buffering,
        index: 1,
        updatePosition: const Duration(seconds: 12),
        updateTime: at,
        bufferedPosition: const Duration(seconds: 40),
        duration: const Duration(minutes: 3),
      ),
    );

    final state = handler.playbackState.value;
    expect(state.processingState, AudioProcessingState.buffering);
    expect(state.playing, isTrue);
    expect(state.updatePosition, const Duration(seconds: 12));
    expect(state.updateTime, at);
    expect(state.bufferedPosition, const Duration(seconds: 40));
    expect(state.queueIndex, 1);
    expect(handler.mediaItem.value, items[1]);
  });
}
