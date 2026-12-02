// The playback providers of WI-025, read through a ProviderContainer as
// screens will read them, on the real OffbeatAudioHandler over the fake
// engine (fictional items, no audio).
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/play_queue.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';
import 'package:offbeat_music/features/player/domain/playback_progress.dart';
import 'package:offbeat_music/features/player/domain/playback_status.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_playback_clock.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

Uri uriOf(int n) => Uri.parse('content://media/external/audio/media/$n');

/// Fictional queue items (no real music); item n lasts n minutes.
MediaItem item(int n) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Test Artist',
  duration: Duration(minutes: n),
  extras: {OffbeatMediaItems.uriKey: uriOf(n).toString()},
);

const zero = Duration.zero;
const tick = PlaybackProgress.uiTick;

void main() {
  late FakePlaybackEngine engine;
  late FakeSourceAvailability availability;
  late FakeTimers timers;
  late FakePlaybackClock clock;
  late OffbeatAudioHandler handler;
  late ProviderContainer container;
  final items = [for (var n = 1; n <= 4; n++) item(n)];

  setUp(() {
    clock = FakePlaybackClock();
    engine = FakePlaybackEngine()..now = () => clock.now;
    availability = FakeSourceAvailability();
    timers = FakeTimers();
    handler = OffbeatAudioHandler(
      engine,
      availability,
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
      timer: timers.start,
    );
    container = ProviderContainer.test(
      overrides: [
        audioHandlerProvider.overrideWithValue(handler),
        playbackClockProvider.overrideWithValue(clock.clock),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    if (!engine.disposed) await handler.dispose();
  });

  /// Every value [provider] notifies, from now on (the subscription keeps an
  /// auto-dispose provider alive).
  List<T> record<T>(ProviderListenable<T> provider) {
    final values = <T>[];
    container.listen<T>(provider, (_, next) => values.add(next));
    return values;
  }

  /// Lets the handler's streams reach the providers.
  Future<void> settle() => pumpEventQueue();

  PlayerControls controls() => container.read(playerControlsProvider);

  test('every provider has a value before anything is queued', () {
    expect(container.read(currentTrackProvider), isNull);
    expect(container.read(playbackStatusProvider), PlaybackStatus.idle);
    expect(container.read(playbackPositionProvider), PlaybackProgress.none);
    expect(container.read(playQueueProvider), PlayQueue.empty);
    expect(container.read(upNextProvider), isEmpty);
    expect(container.read(shuffleEnabledProvider), isFalse);
    expect(container.read(repeatModeProvider), RepeatMode.off);
  });

  group('current track', () {
    test('follows the queue and skips', () async {
      final tracks = record(currentTrackProvider);
      await handler.setQueue(items, startIndex: 1);
      await settle();
      expect(container.read(currentTrackProvider), items[1]);

      await controls().skipToNext();
      await settle();
      expect(tracks, [items[1], items[2]]);
    });

    test('the playing song sent again with new tags notifies (WI-046: a tag '
        'edit shows on Now Playing)', () async {
      await handler.setQueue(items, startIndex: 1);
      await settle();
      final tracks = record(currentTrackProvider);

      await handler.updateMediaItem(items[1].copyWith(title: 'Renamed'));
      await settle();

      expect([for (final t in tracks) t?.title], ['Renamed']);
      expect(container.read(currentTrackProvider)!.title, 'Renamed');
    });
  });

  group('playback status', () {
    test('paused and ready after a queue is set, then playing', () async {
      await handler.setQueue(items);
      await settle();
      expect(
        container.read(playbackStatusProvider),
        const PlaybackStatus(phase: PlayerPhase.ready),
      );

      await controls().play();
      await settle();
      final status = container.read(playbackStatusProvider);
      expect(
        status,
        const PlaybackStatus(playing: true, phase: PlayerPhase.ready),
      );
      expect(status.showsPause, isTrue);
    });

    test('notifies on a change of phase or play / pause only, not on every '
        'position the engine reports', () async {
      await handler.setQueue(items);
      await controls().play();
      await settle();
      final statuses = record(playbackStatusProvider);

      for (var s = 1; s <= 5; s++) {
        engine.push(
          EngineSnapshot(
            playing: true,
            processing: EngineProcessing.ready,
            index: 0,
            updatePosition: Duration(seconds: s),
            updateTime: clock.now,
          ),
        );
      }
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.buffering,
          index: 0,
          updatePosition: const Duration(seconds: 6),
          updateTime: clock.now,
        ),
      );
      await settle();

      expect(statuses, [
        const PlaybackStatus(playing: true, phase: PlayerPhase.buffering),
      ]);
      expect(statuses.single.isWaiting, isTrue);
    });

    test('an error carries its message', () async {
      availability.missing = {uriOf(1), uriOf(2)};
      await handler.setQueue([item(1), item(2)]);
      await settle();

      final status = container.read(playbackStatusProvider);
      expect(status.phase, PlayerPhase.error);
      expect(status.playing, isFalse);
      expect(status.errorMessage, 'No item in the queue can be opened');
    });
  });

  group('queue and up next', () {
    test('up next follows the current item in queue order', () async {
      await handler.setQueue(items, startIndex: 1);
      await settle();
      final queue = container.read(playQueueProvider);
      expect(queue.items, items);
      expect(queue.currentIndex, 1);
      expect(container.read(upNextProvider), [
        QueueEntry(2, items[2]),
        QueueEntry(3, items[3]),
      ]);

      await controls().skipToNext();
      await settle();
      expect(container.read(upNextProvider), [QueueEntry(3, items[3])]);
    });

    test('with shuffle on, up next is the shuffled play order', () async {
      await handler.setQueue(items, startIndex: 1);
      await controls().setShuffle(true);
      await settle();

      // The fake shuffles to: the current item, then the others from the
      // last down.
      expect(engine.playOrder, [1, 3, 2, 0]);
      expect(container.read(shuffleEnabledProvider), isTrue);
      expect(container.read(playQueueProvider).playOrder, [1, 3, 2, 0]);
      expect(
        [for (final e in container.read(upNextProvider)) e.index],
        [3, 2, 0],
      );

      await controls().skipToNext();
      await settle();
      expect([for (final e in container.read(upNextProvider)) e.index], [2, 0]);

      await controls().toggleShuffle();
      await settle();
      expect(container.read(shuffleEnabledProvider), isFalse);
      expect(
        [for (final e in container.read(upNextProvider)) e.index],
        [],
        reason: 'queue order from the current item (the last one)',
      );
    });

    test('a new queue with shuffle on: up next uses the new order, not the '
        "previous queue's", () async {
      await handler.setQueue(items);
      await controls().setShuffle(true);
      await settle();

      final three = [item(5), item(6), item(7)];
      await handler.setQueue(three, startIndex: 1);
      await settle();
      expect(container.read(playQueueProvider).playOrder, engine.playOrder);
      expect(engine.playOrder, [1, 2, 0]);
      expect(container.read(upNextProvider), [
        QueueEntry(2, three[2]),
        QueueEntry(0, three[0]),
      ]);
    });

    test('repeat all: up next wraps; the repeat button cycles off → all → '
        'one → off', () async {
      await handler.setQueue(items, startIndex: 2);
      await settle();
      final modes = record(repeatModeProvider);

      await controls().cycleRepeat();
      await settle();
      expect(container.read(repeatModeProvider), RepeatMode.all);
      expect(engine.repeat, EngineRepeat.all);
      expect(
        [for (final e in container.read(upNextProvider)) e.index],
        [3, 0, 1],
      );

      await controls().cycleRepeat();
      await settle();
      expect(container.read(repeatModeProvider), RepeatMode.one);
      expect([for (final e in container.read(upNextProvider)) e.index], [3]);
      await controls().cycleRepeat();
      await settle();
      expect(modes, [RepeatMode.all, RepeatMode.one, RepeatMode.off]);
      expect([for (final e in container.read(upNextProvider)) e.index], [3]);

      await controls().setRepeat(RepeatMode.one);
      await settle();
      expect(engine.repeat, EngineRepeat.one);
    });

    test('a queue rebuilt after a stall shows without the gone item', () async {
      await handler.setQueue(items);
      await controls().play();
      await settle();
      availability.missing = {uriOf(2)};

      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.buffering,
          index: 1,
          updateTime: clock.now,
        ),
      );
      await timers.elapse(OffbeatAudioHandler.defaultStallLimit);

      final queue = container.read(playQueueProvider);
      expect(queue.items, [items[0], items[2], items[3]]);
      expect(queue.current, items[2]);
      expect(container.read(upNextProvider), [QueueEntry(2, items[3])]);
    });
  });

  group('position (throttled for the UI)', () {
    test('a paused queue: where it stopped, the length of the item, no '
        'timer', () async {
      await handler.setQueue(
        items,
        startIndex: 2,
        startPosition: const Duration(minutes: 1),
      );
      await settle();

      expect(
        container.read(playbackPositionProvider),
        const PlaybackProgress(
          position: Duration(minutes: 1),
          duration: Duration(minutes: 3),
        ),
      );
      expect(clock.active, 0);
    });

    test('while playing it moves every UI tick, and only then', () async {
      await handler.setQueue(items, startIndex: 1);
      final positions = record(playbackPositionProvider);
      await controls().play();
      await settle();
      expect(clock.active, 1);
      expect(clock.periods.last, tick);
      positions.clear();

      clock.elapse(const Duration(seconds: 1));
      expect(positions, hasLength(5), reason: '1 s at one value per 200 ms');
      expect(
        [for (final p in positions) p.position],
        [for (var t = 1; t <= 5; t++) tick * t],
      );
      expect(
        container.read(playbackPositionProvider).duration,
        items[1].duration,
      );

      clock.elapse(tick ~/ 2);
      expect(positions, hasLength(5), reason: 'no value between two ticks');
    });

    test('pause stops the ticks; a seek shows at once', () async {
      await handler.setQueue(items, startIndex: 1);
      final positions = record(playbackPositionProvider);
      await controls().play();
      await settle();
      clock.elapse(const Duration(seconds: 2));

      engine.position = const Duration(seconds: 2);
      await controls().pause();
      await settle();
      expect(clock.active, 0);
      expect(positions.last.position, const Duration(seconds: 2));

      positions.clear();
      clock.elapse(const Duration(seconds: 5));
      expect(positions, isEmpty);

      await controls().seek(const Duration(seconds: 70));
      await settle();
      expect(positions.single.position, const Duration(seconds: 70));
    });

    test('loading or buffering does not move it', () async {
      await handler.setQueue(items);
      await controls().play();
      await settle();
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.buffering,
          index: 0,
          updatePosition: const Duration(seconds: 9),
          updateTime: clock.now,
        ),
      );
      await settle();
      expect(clock.active, 0);
      clock.elapse(const Duration(seconds: 3));
      expect(
        container.read(playbackPositionProvider).position,
        const Duration(seconds: 9),
      );
    });

    test('never past the length of the item', () async {
      await handler.setQueue(items); // item 1 lasts 1 minute
      await controls().seek(const Duration(seconds: 59));
      await controls().play();
      await settle();
      final positions = record(playbackPositionProvider);

      clock.elapse(const Duration(seconds: 3));
      expect(
        container.read(playbackPositionProvider).position,
        const Duration(minutes: 1),
      );
      expect(
        positions.where((p) => p.position == const Duration(minutes: 1)),
        hasLength(1),
        reason: 'the same value is not sent again',
      );
    });

    test('no timer runs once nothing listens', () async {
      await handler.setQueue(items);
      await controls().play();
      final subscription = container.listen(
        playbackPositionProvider,
        (_, _) {},
      );
      await settle();
      expect(clock.active, 1);

      subscription.close();
      await settle();
      expect(clock.active, 0);
    });

    test('a seek into a deleted file (BUG-002 follow-up): the seek '
        'completes at the rebuild and the position is where playback '
        'really is', () async {
      await handler.setQueue(items);
      await controls().play();
      await settle();
      final positions = record(playbackPositionProvider);
      availability.missing = {uriOf(1)};
      engine
        ..stalls = {0}
        ..onSetSources = () => engine.stalls = {};

      var done = false;
      final seek = controls().seek(const Duration(seconds: 40));
      unawaited(seek.then((_) => done = true));
      await settle();
      expect(done, isFalse);
      expect(
        container.read(playbackPositionProvider).position,
        const Duration(seconds: 40),
        reason: 'stuck at the seek target: not moving on',
      );
      clock.elapse(const Duration(seconds: 3));
      expect(
        container.read(playbackPositionProvider).position,
        const Duration(seconds: 40),
      );

      await timers.elapse(OffbeatAudioHandler.defaultStallLimit);
      await seek;
      expect(done, isTrue);
      expect(container.read(currentTrackProvider), items[1]);
      expect(
        container.read(playbackPositionProvider),
        PlaybackProgress(duration: items[1].duration),
      );
      expect(positions.last.position, zero);
      expect(container.read(playbackStatusProvider).playing, isTrue);
      expect(clock.active, 1, reason: 'playing again: ticking again');
    });
  });

  group('controls', () {
    test('play / pause toggles; skip to a queue item', () async {
      await handler.setQueue(items);
      await controls().playPause();
      await settle();
      expect(container.read(playbackStatusProvider).playing, isTrue);
      await controls().playPause();
      await settle();
      expect(container.read(playbackStatusProvider).playing, isFalse);

      await controls().skipToQueueItem(3);
      await settle();
      expect(container.read(currentTrackProvider), items[3]);

      engine.position = const Duration(seconds: 10);
      await controls().skipToPrevious();
      await settle();
      expect(
        container.read(currentTrackProvider),
        items[3],
        reason: 'more than 3 s played: restarts the item',
      );
      expect(container.read(playbackPositionProvider).position, zero);
    });
  });
}
