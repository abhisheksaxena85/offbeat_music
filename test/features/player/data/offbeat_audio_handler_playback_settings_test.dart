// WI-042: speed, normalise volume (ReplayGain + loudness enhancer) and
// gapless on / off in OffbeatAudioHandler, on the fake engine.
import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:offbeat_music/features/player/domain/loudness.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

/// A fictional queue item with the given ReplayGain values.
MediaItem item(int n, {ReplayGain gain = ReplayGain.none}) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Test Artist',
  album: 'Test Album',
  duration: const Duration(minutes: 3),
  extras: {
    OffbeatMediaItems.uriKey: 'content://media/external/audio/$n',
    OffbeatMediaItems.trackGainKey: ?gain.trackGainDb,
    OffbeatMediaItems.trackPeakKey: ?gain.trackPeak,
    OffbeatMediaItems.albumGainKey: ?gain.albumGainDb,
    OffbeatMediaItems.albumPeakKey: ?gain.albumPeak,
  },
);

final class FakeDeviceLoudness implements DeviceLoudness {
  final boosts = <double>[];
  bool refuse = false;

  @override
  Future<void> setBoost(double db) async {
    if (refuse) throw StateError('No loudness enhancer');
    boosts.add(db);
  }
}

void main() {
  late FakePlaybackEngine engine;
  late FakeAudioFocus focus;
  late FakeDeviceLoudness loudness;
  late FakeTimers timers;
  late OffbeatAudioHandler handler;

  const quiet = ReplayGain(trackGainDb: -6.0206, albumGainDb: -12.0412);
  const soft = ReplayGain(trackGainDb: 3, trackPeak: 0.5);
  final items = [item(1, gain: quiet), item(2, gain: soft), item(3)];

  setUp(() {
    engine = FakePlaybackEngine();
    focus = FakeAudioFocus();
    loudness = FakeDeviceLoudness();
    timers = FakeTimers();
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: focus,
      preferences: FakeInterruptionPreferences(),
      loudness: loudness,
      timer: timers.start,
    );
  });

  tearDown(() async {
    if (!engine.disposed) await handler.dispose();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('speed', () {
    test('goes to the engine and into the playback state', () async {
      await handler.updateQueue(items);
      await handler.setSpeed(1.25);
      expect(engine.speed, 1.25);
      expect(handler.playbackState.value.speed, 1.25);
    });

    test('kept within 0.5–2.0; the same speed again sends nothing', () async {
      await handler.setSpeed(3);
      expect(engine.speed, 2.0);
      await handler.setSpeed(0.1);
      expect(engine.speed, 0.5);
      engine.calls.clear();
      await handler.setSpeed(0.5);
      expect(engine.calls, isEmpty);
    });

    test('normal speed is never sent at start', () async {
      await handler.updateQueue(items);
      await handler.setSpeed(1);
      expect(engine.calls.where((c) => c.startsWith('setSpeed')), isEmpty);
      expect(handler.playbackState.value.speed, 1);
    });
  });

  group('normalise volume', () {
    test('off (the default): every item plays unchanged', () async {
      await handler.updateQueue(items);
      await handler.skipToQueueItem(1);
      expect(engine.volume, 1);
      expect(loudness.boosts, isEmpty);
    });

    test('a negative track gain turns the volume down', () async {
      await handler.updateQueue(items);
      await handler.setNormaliseVolume(true);
      expect(engine.volume, closeTo(0.5, 1e-4));
      expect(loudness.boosts, isEmpty);
    });

    test('a positive gain boosts through the loudness enhancer, '
        'within the peak, and back off on an untagged item', () async {
      await handler.updateQueue(items);
      await handler.setNormaliseVolume(true);
      await handler.skipToQueueItem(1);
      await settle();
      expect(engine.volume, 1);
      // +3 dB asked; peak 0.5 allows up to +6.02 dB.
      expect(loudness.boosts.single, closeTo(3, 1e-9));

      await handler.skipToQueueItem(2);
      await settle();
      expect(loudness.boosts.last, 0);
      expect(engine.volume, 1);
    });

    test('turning it off mid-song restores the volume at once', () async {
      await handler.updateQueue(items);
      await handler.setNormaliseVolume(true);
      await handler.setNormaliseVolume(false);
      expect(engine.volume, 1);
    });

    test('the album gain while a queue from an album plays in order', () async {
      await handler.setQueue(
        items,
        source: AlbumPlaySource(MediaId.mediaStore(7)),
      );
      await handler.setNormaliseVolume(true);
      await settle();
      expect(engine.volume, closeTo(0.25, 1e-4));

      // Shuffled, songs come from anywhere: the track gain.
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await settle();
      expect(engine.volume, closeTo(0.5, 1e-4));
    });

    test('the track gain for any other queue', () async {
      await handler.setQueue(items, source: PlaySource.liked);
      await handler.setNormaliseVolume(true);
      expect(engine.volume, closeTo(0.5, 1e-4));
    });

    test('combines with ducking and the sleep fade', () async {
      await handler.updateQueue(items);
      await handler.setNormaliseVolume(true);
      focus.interrupt(InterruptionKind.duck, begin: true);
      await settle();
      expect(
        engine.volume,
        closeTo(0.5 * OffbeatAudioHandler.duckedVolume, 1e-4),
      );
      focus.interrupt(InterruptionKind.duck, begin: false);
      await settle();
      expect(engine.volume, closeTo(0.5, 1e-4));
    });

    test('a boost the device refuses is tried again with the next', () async {
      loudness.refuse = true;
      await handler.updateQueue(items);
      await handler.setNormaliseVolume(true);
      await handler.skipToQueueItem(1);
      await settle();
      expect(loudness.boosts, isEmpty);
      loudness.refuse = false;
      await handler.skipToQueueItem(2);
      await settle();
      expect(loudness.boosts, [0]);
    });
  });

  group('gapless', () {
    Future<void> playingFirst() async {
      await handler.updateQueue(items);
      await handler.play();
      engine.calls.clear();
    }

    test(
      'on (the default): an item runs into the next with no pause',
      () async {
        await playingFirst();
        engine.autoAdvance(1);
        await settle();
        expect(engine.calls, isEmpty);
        expect(engine.snapshot.playing, isTrue);
      },
    );

    test('off: pauses at the next item\'s start for 2 s, shown as playing, '
        'then plays', () async {
      await handler.setGapless(false);
      await playingFirst();
      engine.autoAdvance(1);
      await settle();
      expect(engine.calls, ['pause', 'seek(0:00:00.000000, index: 1)']);
      expect(engine.snapshot.playing, isFalse);
      final state = handler.playbackState.value;
      expect(state.playing, isTrue);
      expect(state.speed, 0);
      expect(state.queueIndex, 1);

      await timers.elapse(const Duration(milliseconds: 1999));
      expect(engine.snapshot.playing, isFalse);
      await timers.elapse(const Duration(milliseconds: 1));
      expect(engine.calls.last, 'play');
      expect(engine.snapshot.playing, isTrue);
      expect(handler.playbackState.value.speed, 1);
    });

    test('off: no pause when repeat one restarts the item', () async {
      await handler.setGapless(false);
      await handler.setRepeatMode(AudioServiceRepeatMode.one);
      await playingFirst();
      engine.autoAdvance(0);
      await settle();
      expect(engine.calls, isEmpty);
    });

    test('pause during the gap stays paused', () async {
      await handler.setGapless(false);
      await playingFirst();
      engine.autoAdvance(1);
      await settle();
      await handler.pause();
      expect(handler.playbackState.value.playing, isFalse);
      await timers.elapse(const Duration(seconds: 3));
      expect(engine.snapshot.playing, isFalse);
    });

    test('a skip during the gap plays the skipped-to item at once', () async {
      await handler.setGapless(false);
      await playingFirst();
      engine.autoAdvance(1);
      await settle();
      await handler.skipToNext();
      expect(engine.snapshot.index, 2);
      expect(engine.snapshot.playing, isTrue);
      engine.calls.clear();
      await timers.elapse(const Duration(seconds: 3));
      expect(engine.calls, isEmpty);
    });

    test('turning gapless on during the gap plays on', () async {
      await handler.setGapless(false);
      await playingFirst();
      engine.autoAdvance(1);
      await settle();
      await handler.setGapless(true);
      expect(engine.snapshot.playing, isTrue);
      expect(timers.active, 0);
    });

    test('a call during the gap resumes after it', () async {
      await handler.setGapless(false);
      await playingFirst();
      engine.autoAdvance(1);
      await settle();
      focus.interrupt(InterruptionKind.pause, begin: true);
      await settle();
      expect(handler.playbackState.value.playing, isFalse);
      focus.interrupt(InterruptionKind.pause, begin: false);
      await settle();
      expect(engine.snapshot.playing, isTrue);
    });

    test('a new queue ends the gap, paused', () async {
      await handler.setGapless(false);
      await playingFirst();
      engine.autoAdvance(1);
      await settle();
      await handler.updateQueue(items);
      await timers.elapse(const Duration(seconds: 3));
      expect(engine.snapshot.playing, isFalse);
      expect(handler.playbackState.value.playing, isFalse);
    });
  });
}
