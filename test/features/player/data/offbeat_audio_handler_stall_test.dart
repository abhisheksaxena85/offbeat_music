// BUG-002: a queued file deleted after the queue was set. just_audio 0.10.6
// reports nothing for it and stays loading or buffering once it prepares
// that item (WI-024 execution log), so the handler watches for a stall.
// The fake engine stands in for that stall with a pushed loading or
// buffering state that never ends on its own.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_failure.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

Uri uriOf(int n) => Uri.parse('content://media/external/audio/media/$n');

/// Fictional queue items (no real music).
MediaItem item(int n, {String? uri}) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Test Artist',
  duration: const Duration(minutes: 3),
  extras: {OffbeatMediaItems.uriKey: uri ?? uriOf(n).toString()},
);

const zero = Duration.zero;
const limit = OffbeatAudioHandler.defaultStallLimit;
const ms = Duration(milliseconds: 1);

void main() {
  late FakePlaybackEngine engine;
  late FakeSourceAvailability availability;
  late FakeTimers timers;
  late OffbeatAudioHandler handler;
  late List<PlaybackFailure> failures;
  final items = [item(1), item(2), item(3)];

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

  /// Sets [queue], plays from [start] and forgets the calls so far.
  Future<void> playing(List<MediaItem> queue, {int start = 0}) async {
    await handler.setQueue(queue, startIndex: start);
    await handler.play();
    await pumpEventQueue();
    engine.calls.clear();
    availability.checks.clear();
  }

  /// The engine gets stuck on the item at [index], as just_audio does.
  void stall(
    int index, {
    EngineProcessing processing = EngineProcessing.buffering,
    bool playing = true,
  }) => engine.push(
    EngineSnapshot(
      playing: playing,
      processing: processing,
      index: index,
      updatePosition: engine.position,
      duration: const Duration(minutes: 3),
    ),
  );

  PlaybackState state() => handler.playbackState.value;

  test('the limit leaves room for slow files (BUG-002 measurements)', () {
    expect(limit, greaterThanOrEqualTo(const Duration(seconds: 2)));
    expect(limit, lessThanOrEqualTo(const Duration(seconds: 5)));
    expect(
      OffbeatAudioHandler(
        FakePlaybackEngine(),
        availability,
        focus: FakeAudioFocus(),
        preferences: FakeInterruptionPreferences(),
      ).stallLimit,
      limit,
    );
  });

  group('deleted current item', () {
    test(
      'left out; the next item plays from its start; reported once',
      () async {
        await playing(items);
        engine.position = const Duration(minutes: 1);
        availability.missing = {uriOf(1)};

        stall(0);
        await timers.elapse(limit - ms);
        expect(availability.checks, isEmpty, reason: 'not stuck long enough');
        expect(engine.calls, isEmpty);

        await timers.elapse(ms);
        expect(availability.checks, [
          [uriOf(1), uriOf(2), uriOf(3)],
        ]);
        expect(engine.calls, ['stop', 'setSources(2, index: 0)', 'play']);
        expect(engine.sources, [uriOf(2), uriOf(3)]);
        expect(engine.position, zero);
        expect(handler.queue.value, [items[1], items[2]]);
        expect(handler.mediaItem.value, items[1]);
        expect(state().playing, isTrue);
        expect(state().processingState, AudioProcessingState.ready);
        expect(state().queueIndex, 0);

        final failure = failures.single;
        expect(failure.index, 0);
        expect(failure.item, items[0]);
        expect(failure.cause, PlaybackFailureCause.notOpenable);
        expect(failure.skipped, isTrue);

        await timers.elapse(limit * 5);
        expect(failures, hasLength(1), reason: 'reported once');
        expect(availability.checks, hasLength(1));
        expect(engine.calls, ['stop', 'setSources(2, index: 0)', 'play']);
      },
    );

    test('while paused: left out, stays paused', () async {
      await playing(items);
      await handler.pause();
      engine.calls.clear();
      availability.missing = {uriOf(1)};

      stall(0, processing: EngineProcessing.loading, playing: false);
      await timers.elapse(limit);

      expect(engine.calls, ['stop', 'setSources(2, index: 0)']);
      expect(handler.mediaItem.value, items[1]);
      expect(state().playing, isFalse);
      expect(failures.single.skipped, isTrue);
    });
  });

  group('deleted next item during a gapless join', () {
    test('stuck before the join: the current item goes on from where it was, '
        'then runs into the item after the gone one', () async {
      await playing(items);
      engine.position = const Duration(minutes: 2, seconds: 58);
      availability.missing = {uriOf(2)};

      // The engine cannot buffer across the join into the gone file.
      stall(0);
      await timers.elapse(limit);

      expect(engine.calls, ['stop', 'setSources(2, index: 0)', 'play']);
      expect(engine.sources, [uriOf(1), uriOf(3)]);
      expect(engine.position, const Duration(minutes: 2, seconds: 58));
      expect(handler.mediaItem.value, items[0]);
      expect(failures.single.index, 1);
      expect(failures.single.item, items[1]);

      // The join itself: no command, as for any gapless join.
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.ready,
          index: 1,
        ),
      );
      await timers.elapse(limit * 3);
      expect(engine.calls, ['stop', 'setSources(2, index: 0)', 'play']);
      expect(handler.mediaItem.value, items[2]);
      expect(failures, hasLength(1));
    });

    test(
      'stuck on the gone item after the join: the one after it plays',
      () async {
        await playing(items);
        availability.missing = {uriOf(2)};

        stall(1, processing: EngineProcessing.loading);
        await timers.elapse(limit);

        expect(engine.calls, ['stop', 'setSources(2, index: 1)', 'play']);
        expect(engine.position, zero);
        expect(handler.mediaItem.value, items[2]);
        expect(state().playing, isTrue);
        expect(failures.single.index, 1);
      },
    );

    test('several gone items are all left out and reported at once', () async {
      final five = [for (var n = 1; n <= 5; n++) item(n)];
      await playing(five);
      availability.missing = {uriOf(2), uriOf(3), uriOf(5)};

      stall(1, processing: EngineProcessing.loading);
      await timers.elapse(limit);

      expect(engine.calls, ['stop', 'setSources(2, index: 1)', 'play']);
      expect(handler.queue.value, [five[0], five[3]]);
      expect(handler.mediaItem.value, five[3]);
      expect([for (final f in failures) f.index], [1, 2, 4]);
      expect(failures.every((f) => f.skipped), isTrue);
    });
  });

  group('respecting shuffle and repeat', () {
    test('shuffle on: the next item in the same shuffled order plays, and '
        'the order of the rest is kept', () async {
      final five = [for (var n = 1; n <= 5; n++) item(n)];
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await playing(five);
      // The fake's shuffled order from 0: [0, 4, 3, 2, 1].
      expect(engine.playOrder, [0, 4, 3, 2, 1]);
      await handler.skipToNext(); // to 4
      engine.calls.clear();
      availability.missing = {uriOf(4)}; // queue index 3, next in order

      stall(3, processing: EngineProcessing.loading);
      await timers.elapse(limit);

      // Kept 0, 1, 2, 4 → new 0, 1, 2, 3; order [0, 4, 2, 1] → [0, 3, 2, 1];
      // after the gone item comes old 2 = new 2.
      expect(engine.calls, [
        'stop',
        'setSources(4, index: 2, order: [0, 3, 2, 1])',
        'play',
      ]);
      expect(engine.playOrder, [0, 3, 2, 1]);
      expect(handler.mediaItem.value, five[2]);
      expect(state().shuffleMode, AudioServiceShuffleMode.all);
      expect(failures.single.index, 3);

      await handler.skipToNext();
      expect(handler.mediaItem.value, five[1], reason: 'same order as before');
      engine.calls.clear();
      await handler.skipToNext();
      expect(engine.calls, isEmpty, reason: 'end of the order, repeat off');
    });

    test('repeat all: the gone last item wraps to the first', () async {
      await handler.setRepeatMode(AudioServiceRepeatMode.all);
      await playing(items, start: 2);
      availability.missing = {uriOf(3)};

      stall(2);
      await timers.elapse(limit);

      expect(engine.calls, ['stop', 'setSources(2, index: 0)', 'play']);
      expect(handler.mediaItem.value, items[0]);
      expect(state().repeatMode, AudioServiceRepeatMode.all);
      expect(engine.repeat, EngineRepeat.all);
      expect(failures.single.skipped, isTrue);
    });

    test('repeat one: the gone item is not looped; the next plays', () async {
      await handler.setRepeatMode(AudioServiceRepeatMode.one);
      await playing(items, start: 1);
      availability.missing = {uriOf(2)};

      stall(1);
      await timers.elapse(limit);

      expect(engine.calls, ['stop', 'setSources(2, index: 1)', 'play']);
      expect(handler.mediaItem.value, items[2]);
      expect(state().repeatMode, AudioServiceRepeatMode.one);
    });
  });

  group('every remaining item deleted', () {
    test('all of them: playback stops cleanly, each reported once', () async {
      await playing(items);
      availability.missing = {uriOf(1), uriOf(2), uriOf(3)};

      stall(0);
      await timers.elapse(limit);

      expect(engine.calls, ['stop', 'setSources(0, index: 0)']);
      expect(handler.queue.value, isEmpty);
      expect(handler.mediaItem.value, isNull);
      expect([for (final f in failures) f.index], [0, 1, 2]);
      expect(failures.every((f) => !f.skipped), isTrue);
      expect(state().processingState, AudioProcessingState.error);
      expect(state().playing, isFalse);
      expect(state().errorMessage, isNotNull);

      await timers.elapse(limit * 5);
      expect(failures, hasLength(3), reason: 'one report each, no more');
      expect(availability.checks, hasLength(1));
      expect(timers.active, 0);
      await handler.play();
      expect(engine.calls, [
        'stop',
        'setSources(0, index: 0)',
      ], reason: 'no play');
    });

    test('all after the current one (repeat off): stops at the start of what '
        'is left, with an error state; play starts it again', () async {
      await playing(items, start: 1);
      availability.missing = {uriOf(2), uriOf(3)};

      stall(1, processing: EngineProcessing.loading);
      await timers.elapse(limit);

      expect(engine.calls, ['stop', 'setSources(1, index: 0)']);
      expect(handler.queue.value, [items[0]]);
      expect([for (final f in failures) f.index], [1, 2]);
      expect(failures.every((f) => !f.skipped), isTrue);
      expect(state().processingState, AudioProcessingState.error);
      expect(state().playing, isFalse);

      await handler.play();
      expect(engine.calls.last, 'play');
      expect(handler.mediaItem.value, items[0]);
    });
  });

  group('slow but present file', () {
    test(
      'never skipped: checked once per limit while stuck, nothing changes',
      () async {
        await playing(items);

        stall(1);
        await timers.elapse(limit * 3);

        expect(availability.checks, hasLength(3));
        expect(engine.calls, isEmpty);
        expect(failures, isEmpty);
        expect(handler.queue.value, items);
        expect(handler.mediaItem.value, items[1]);
        expect(state().processingState, AudioProcessingState.buffering);
        expect(state().playing, isTrue);

        // It gets there: the watch stops.
        engine.push(
          EngineSnapshot(
            playing: true,
            processing: EngineProcessing.ready,
            index: 1,
          ),
        );
        await timers.elapse(limit * 3);
        expect(availability.checks, hasLength(3));
        expect(timers.active, 0);
        expect(failures, isEmpty);
      },
    );

    test('buffering shorter than the limit is never checked', () async {
      await playing(items);

      for (var i = 0; i < 5; i++) {
        stall(0);
        await timers.elapse(limit - ms);
        engine.push(
          EngineSnapshot(
            playing: true,
            processing: EngineProcessing.ready,
            index: 0,
          ),
        );
      }
      await timers.elapse(limit * 2);

      expect(availability.checks, isEmpty);
      expect(engine.calls, isEmpty);
    });

    test('states of the same stall do not restart the limit', () async {
      await playing(items);

      stall(0);
      await timers.elapse(limit ~/ 2);
      stall(0); // a position update while still buffering
      await timers.elapse(limit ~/ 2);

      expect(availability.checks, hasLength(1));
    });

    test('the check failing skips nothing; a later one still works', () async {
      await playing(items);
      availability.error = StateError('plugin gone');

      stall(0);
      await timers.elapse(limit);
      expect(availability.checks, hasLength(1));
      expect(engine.calls, isEmpty);
      expect(failures, isEmpty);

      availability
        ..error = null
        ..missing = {uriOf(1)};
      await timers.elapse(limit);
      expect(engine.calls, ['stop', 'setSources(2, index: 0)', 'play']);
      expect(failures.single.index, 0);
    });
  });

  group('one stall across several items', () {
    test('slow engine errors one after another: checked after the limit from '
        'when playback stopped, not from the last item', () async {
      final four = [for (var n = 1; n <= 4; n++) item(n)];
      await playing(four);
      availability.missing = {uriOf(1), uriOf(2)};
      engine.stalls = {1};

      stall(0); // a seek into the deleted current file
      await timers.elapse(limit - const Duration(milliseconds: 500));
      // just_audio reports the current file about 3 s later; the skip
      // lands on the next deleted file, where it gets stuck.
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.idle,
          index: 0,
        ),
      );
      engine.fail(index: 0, code: 0, message: 'Source error');
      await pumpEventQueue();
      expect(engine.calls, ['seek($zero, index: 1)']);
      expect(availability.checks, isEmpty);

      await timers.elapse(const Duration(milliseconds: 500));
      expect(availability.checks, hasLength(1), reason: 'at the limit');
      expect(engine.calls, [
        'seek($zero, index: 1)',
        'stop',
        'setSources(2, index: 0)',
        'play',
      ]);
      expect(handler.queue.value, [four[2], four[3]]);
      expect(handler.mediaItem.value, four[2]);
      expect(state().playing, isTrue);
    });

    test(
      'an item the engine-error skip reported is not reported again',
      () async {
        final four = [for (var n = 1; n <= 4; n++) item(n)];
        await playing(four);
        availability.missing = {uriOf(1), uriOf(2)};
        engine.stalls = {1};

        engine.push(
          EngineSnapshot(
            playing: true,
            processing: EngineProcessing.idle,
            index: 0,
          ),
        );
        engine.fail(index: 0, code: 0, message: 'Source error');
        await timers.elapse(limit);

        expect(
          [for (final f in failures) (f.index, f.cause)],
          [
            (0, PlaybackFailureCause.playbackError),
            (1, PlaybackFailureCause.notOpenable),
          ],
        );
        expect([for (final f in failures) f.item], [four[0], four[1]]);
      },
    );

    test('an engine error during the rebuild is ignored', () async {
      await playing(items);
      availability.missing = {uriOf(1)};
      // The old playlist's error arrives while the new one loads.
      engine.onSetSources = () =>
          engine.fail(index: 0, code: 0, message: 'late error');

      stall(0);
      await timers.elapse(limit);

      expect(failures, hasLength(1));
      expect(failures.single.cause, PlaybackFailureCause.notOpenable);
      expect(engine.calls, ['stop', 'setSources(2, index: 0)', 'play']);
      expect(handler.mediaItem.value, items[1]);
    });
  });

  // WI-025 (owner decision 2026-12-01, BUG-002 follow-up): just_audio
  // never answers a seek into a file deleted after the queue was set once
  // the watchdog releases that player. Every seek must still complete.
  group('a seek into the stall always completes (WI-025)', () {
    /// Tracks whether [future] has completed, and with what error.
    ({bool Function() done, Object? Function() error}) watch(
      Future<void> future,
    ) {
      var done = false;
      Object? error;
      future.then(
        (_) => done = true,
        onError: (Object e) {
          done = true;
          error = e;
        },
      );
      return (done: () => done, error: () => error);
    }

    /// The engine gets stuck on the sources at [indices] until the playlist
    /// is rebuilt (the fake's stalls are by source index, which the rebuilt
    /// playlist renumbers).
    void stallUntilRebuilt(Set<int> indices) {
      engine
        ..stalls = indices
        ..onSetSources = () => engine.stalls = {};
    }

    test('a seek into the deleted current file completes at the rebuild; '
        'the state then shows the next item at its start', () async {
      await playing(items);
      availability.missing = {uriOf(1)};
      stallUntilRebuilt({0});

      final seek = watch(handler.seek(const Duration(minutes: 1)));
      await timers.elapse(limit - ms);
      expect(seek.done(), isFalse, reason: 'the engine has not answered');
      expect(engine.stuckSeeks, hasLength(1));

      await timers.elapse(ms);
      expect(seek.done(), isTrue);
      expect(seek.error(), isNull);
      expect(engine.calls, [
        'seek(0:01:00.000000, index: null)',
        'stop',
        'setSources(2, index: 0)',
        'play',
      ]);
      expect(state().queueIndex, 0);
      expect(handler.mediaItem.value, items[1]);
      expect(state().updatePosition, zero);
      expect(state().playing, isTrue);
      expect(state().processingState, AudioProcessingState.ready);
      expect(failures.single.index, 0);
    });

    test('a seek into a present file stuck because the next one is gone '
        'completes at the rebuild, at the position it went to', () async {
      await playing(items);
      availability.missing = {uriOf(2)};
      stallUntilRebuilt({0});

      final seek = watch(handler.seek(const Duration(minutes: 2, seconds: 59)));
      await timers.elapse(limit);

      expect(seek.done(), isTrue);
      expect(seek.error(), isNull);
      expect(engine.calls.last, 'play');
      expect(engine.sources, [uriOf(1), uriOf(3)]);
      expect(state().queueIndex, 0);
      expect(handler.mediaItem.value, items[0]);
      expect(
        state().updatePosition,
        const Duration(minutes: 2, seconds: 59),
        reason: 'where playback really is: the seek target, same item',
      );
    });

    test('a skip into a deleted file completes at the rebuild', () async {
      await playing(items);
      availability.missing = {uriOf(2)};
      stallUntilRebuilt({1});

      final skip = watch(handler.skipToNext());
      await timers.elapse(limit);

      expect(skip.done(), isTrue);
      expect(skip.error(), isNull);
      expect(handler.queue.value, [items[0], items[2]]);
      expect(handler.mediaItem.value, items[2]);
      expect(state().updatePosition, zero);
    });

    test('skip to a queue item and play from an index complete too', () async {
      await playing(items);
      availability.missing = {uriOf(3)};
      stallUntilRebuilt({2});

      final jump = watch(handler.skipToQueueItem(2));
      await timers.elapse(limit);
      expect(jump.done(), isTrue);
      expect(jump.error(), isNull);
      // Nothing follows item 3: stopped with an error state, as BUG-002.
      expect(state().processingState, AudioProcessingState.error);

      engine.calls.clear();
      stallUntilRebuilt({1});
      availability.missing = {uriOf(2)};
      final play = watch(handler.playFromIndex(1));
      await timers.elapse(limit);
      expect(play.done(), isTrue);
      expect(play.error(), isNull);
    });

    test('a late error from the dropped seek is not thrown', () async {
      await playing(items);
      availability.missing = {uriOf(1)};
      stallUntilRebuilt({0});

      final seek = watch(handler.seek(const Duration(seconds: 30)));
      await timers.elapse(limit);
      expect(seek.done(), isTrue);

      // The old player answers after all, with an error: nobody hears it
      // (an unhandled error would fail this test).
      engine.stuckSeeks.single.completeError(StateError('player released'));
      await pumpEventQueue();
      expect(seek.error(), isNull);
    });

    test('a slow file (nothing gone): the seek waits for the engine', () async {
      await playing(items);
      stallUntilRebuilt({0});

      final seek = watch(handler.seek(const Duration(seconds: 30)));
      await timers.elapse(limit * 3);
      expect(seek.done(), isFalse, reason: 'no rebuild, the engine is slow');
      expect(engine.calls, ['seek(0:00:30.000000, index: null)']);

      engine.stuckSeeks.single.complete();
      await pumpEventQueue();
      expect(seek.done(), isTrue);
      expect(seek.error(), isNull);
    });

    test('a new queue, stop or dispose complete a waiting seek', () async {
      await playing(items);
      engine.stalls = {0};
      final beforeQueue = watch(handler.seek(const Duration(seconds: 10)));
      await handler.setQueue([item(4), item(5)]);
      await pumpEventQueue();
      expect(beforeQueue.done(), isTrue);
      expect(beforeQueue.error(), isNull);
      expect(handler.mediaItem.value?.id, 'ms:4');

      final beforeStop = watch(handler.seek(const Duration(seconds: 10)));
      await pumpEventQueue();
      expect(beforeStop.done(), isFalse);
      await handler.stop();
      await pumpEventQueue();
      expect(beforeStop.done(), isTrue);
      expect(beforeStop.error(), isNull);

      final beforeDispose = watch(handler.seek(const Duration(seconds: 10)));
      await pumpEventQueue();
      expect(beforeDispose.done(), isFalse);
      await handler.dispose();
      await pumpEventQueue();
      expect(beforeDispose.done(), isTrue);
      expect(beforeDispose.error(), isNull);
    });

    test('a seek made while the new queue loads waits for the new playlist, '
        'not the old one', () async {
      await playing(items);
      engine.stalls = {0};
      final old = watch(handler.seek(const Duration(seconds: 10)));
      Future<void>? during;
      engine.onSetSources = () {
        engine.stalls = {0};
        during = handler.seek(const Duration(seconds: 20));
      };
      // The new queue's first item loads stalled too (setSources lands on
      // a stall), so the seek made during the load is answered by nobody.
      await handler.setQueue([item(4), item(5)]);
      engine.onSetSources = null;
      final duringLoad = watch(during!);
      await pumpEventQueue();

      expect(old.done(), isTrue);
      expect(duringLoad.done(), isFalse, reason: 'made in the new playlist');
      await handler.stop();
      await pumpEventQueue();
      expect(duringLoad.done(), isTrue);
    });
  });

  group('what the watch leaves alone', () {
    test('a source that is not a local file', () async {
      final remote = [
        item(1, uri: 'https://example.com/1.mp3'),
        item(2, uri: 'https://example.com/2.mp3'),
      ];
      await playing(remote);

      stall(0);
      await timers.elapse(limit * 3);

      expect(availability.checks, isEmpty);
    });

    test('paused, ready, completed and idle are not stalls', () async {
      await playing(items);
      for (final processing in [
        EngineProcessing.ready,
        EngineProcessing.completed,
        EngineProcessing.idle,
      ]) {
        engine.push(
          EngineSnapshot(playing: false, processing: processing, index: 0),
        );
        await timers.elapse(limit * 2);
      }
      expect(availability.checks, isEmpty);
    });

    test('a new queue set during the check is not touched', () async {
      await playing(items);
      availability
        ..missing = {uriOf(1)}
        ..hold = Completer<void>();

      stall(0);
      await timers.elapse(limit);
      expect(availability.checks, hasLength(1), reason: 'check running');

      final next = [item(4), item(5)];
      final setting = handler.setQueue(next);
      availability.hold!.complete();
      await setting;
      await timers.elapse(ms);

      expect(engine.calls, ['setSources(2, index: 0)']);
      expect(handler.queue.value, next);
      expect(failures, isEmpty);
    });

    test('dispose stops the watch', () async {
      await playing(items);
      stall(0);
      await handler.dispose();

      await timers.elapse(limit * 2);
      expect(availability.checks, isEmpty);
      expect(timers.active, 0);
    });
  });
}
