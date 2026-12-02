// WI-043 session 1: OffbeatAudioHandler with a second player — the
// hand-over of metadata and position at a crossfade, and the same
// equalizer, gain, loudness boost and speed on both players.
import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';
import 'package:offbeat_music/features/player/data/crossfade_engine.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/player/domain/loudness.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_device_equalizer.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

MediaItem item(int n, {ReplayGain gain = ReplayGain.none}) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Test Artist',
  album: 'Test Album $n',
  duration: const Duration(minutes: 3),
  extras: {
    OffbeatMediaItems.uriKey: 'content://media/external/audio/$n',
    OffbeatMediaItems.trackGainKey: ?gain.trackGainDb,
    OffbeatMediaItems.trackPeakKey: ?gain.trackPeak,
  },
);

final class FakeDeviceLoudness implements DeviceLoudness {
  final boosts = <double>[];

  @override
  Future<void> setBoost(double db) async => boosts.add(db);
}

void main() {
  const fade = Duration(seconds: 6);
  const s = Duration(seconds: 1);
  final start = DateTime(2026, 12, 2, 12);

  // Song 1 at half volume; song 2 needs a 3 dB boost (peak 0.5 allows it).
  const quiet = ReplayGain(trackGainDb: -6.0206);
  const soft = ReplayGain(trackGainDb: 3, trackPeak: 0.5);
  final items = [item(1, gain: quiet), item(2, gain: soft), item(3)];
  final quietGain = Loudness.of(quiet, preferAlbum: false);
  final softGain = Loudness.of(soft, preferAlbum: false);

  late FakeTimers timers;
  late FakePlaybackEngine a;
  late FakePlaybackEngine b;
  late FakeDeviceEqualizer eqA;
  late FakeDeviceEqualizer eqB;
  late FakeDeviceLoudness loudA;
  late FakeDeviceLoudness loudB;
  late FakeAudioFocus focus;
  late OffbeatAudioHandler handler;

  DateTime clock() => start.add(timers.now);

  setUp(() {
    timers = FakeTimers();
    a = FakePlaybackEngine()..now = clock;
    b = FakePlaybackEngine()..now = clock;
    eqA = FakeDeviceEqualizer();
    eqB = FakeDeviceEqualizer();
    loudA = FakeDeviceLoudness();
    loudB = FakeDeviceLoudness();
    focus = FakeAudioFocus();
    handler = OffbeatAudioHandler(
      a,
      FakeSourceAvailability(),
      focus: focus,
      preferences: FakeInterruptionPreferences(),
      equalizer: eqA,
      loudness: loudA,
      secondPlayer: CrossfadePlayer(b, equalizer: eqB, loudness: loudB),
      timer: timers.start,
      now: clock,
    );
  });

  tearDown(() async {
    if (!a.disposed) await handler.dispose();
  });

  /// Plays song 1 from 10 s before its end; its fade is due in 3.9 s.
  Future<void> playNearEnd() async {
    await handler.setQueue(items);
    a.position = const Duration(minutes: 2, seconds: 50);
    await handler.play();
  }

  test('off until set; a second player makes it available', () async {
    expect(handler.hasCrossfade, isTrue);
    expect(handler.crossfade, isNull);
    await handler.setCrossfade(fade);
    expect(handler.crossfade, fade);
    await handler.setCrossfade(Duration.zero);
    expect(handler.crossfade, isNull);
  });

  test('off: the queue plays gaplessly on one player', () async {
    await playNearEnd();
    await timers.elapse(s * 20);
    expect(b.calls.where((c) => c == 'play'), isEmpty);
    a.autoAdvance(1);
    expect(handler.mediaItem.value, items[1]);
  });

  test('hand-over: the next song becomes the current item at the start of '
      'the fade, with its position', () async {
    await handler.setCrossfade(fade);
    await playNearEnd();
    expect(handler.mediaItem.value, items[0]);

    await timers.elapse(const Duration(milliseconds: 3900));
    expect(handler.mediaItem.value, items[1]);
    final state = handler.playbackState.value;
    expect(state.queueIndex, 1);
    expect(state.playing, isTrue);
    expect(state.processingState, AudioProcessingState.ready);
    expect(state.updatePosition, Duration.zero);
    expect(a.snapshot.playing, isTrue, reason: 'song 1 is still fading out');

    await timers.elapse(s * 6);
    expect(a.snapshot.playing, isFalse);
    expect(handler.mediaItem.value, items[1]);
    expect(handler.playbackState.value.queueIndex, 1);
  });

  test('normalise: song 1 keeps its gain while fading out; song 2 gets its '
      'own gain and boost on the incoming player', () async {
    await handler.setCrossfade(fade);
    await handler.setNormaliseVolume(true);
    await playNearEnd();
    expect(a.volume, quietGain.volume);

    await timers.elapse(const Duration(milliseconds: 3900) + s * 3);
    expect(a.volume, closeTo(quietGain.volume * 0.70711, 1e-5));
    expect(b.volume, closeTo(softGain.volume * 0.70711, 1e-5));
    expect(loudB.boosts.last, softGain.boostDb);
    expect(loudA.boosts, isEmpty, reason: 'song 1 needed no boost');

    await timers.elapse(s * 3);
    expect(b.volume, closeTo(softGain.volume, 1e-12));
  });

  test('song 2 to song 3 (back on the first player): the boost carries over '
      'at the hand-over, then song 3 gets its own', () async {
    await handler.setCrossfade(fade);
    await handler.setNormaliseVolume(true);
    await playNearEnd();
    await timers.elapse(const Duration(milliseconds: 3900) + s * 6);
    // Song 2 near its end.
    b.push(
      EngineSnapshot(
        playing: true,
        processing: EngineProcessing.ready,
        index: 1,
        updatePosition: const Duration(minutes: 2, seconds: 50),
        updateTime: clock(),
        duration: const Duration(minutes: 3),
      ),
    );
    await timers.elapse(const Duration(milliseconds: 3900));
    expect(handler.mediaItem.value, items[2]);
    expect(loudA.boosts, [softGain.boostDb, 0]);
    expect(loudB.boosts.last, softGain.boostDb, reason: 'song 2 keeps it');
    await timers.elapse(s * 6);
    expect(a.volume, 1);
  });

  test('speed: both players, so the incoming song plays at it', () async {
    await handler.setCrossfade(fade);
    await handler.setSpeed(1.25);
    expect(a.speed, 1.25);
    expect(b.speed, 1.25);
    await playNearEnd();
    // 10 s of song at 1.25× = 8 s: the fade is due in 1.9 s.
    await timers.elapse(const Duration(milliseconds: 1900));
    expect(handler.mediaItem.value, items[1]);
    expect(handler.playbackState.value.speed, 1.25);
  });

  test('equalizer: the same curve on both players', () async {
    eqA.ready(
      DeviceEqualizerInfo(
        bands: [
          for (final hz in [60, 230, 910, 3600, 14000]) DeviceEqBand(hz * 1.0),
        ],
        minDb: -15,
        maxDb: 15,
      ),
    );
    await handler.applyEqualizer(
      EqSettings.preset(
        EqPreset.builtIns.firstWhere((p) => p.id == 'bass-boost'),
        enabled: true,
      ),
    );
    await pumpEventQueue();
    expect(eqA.calls, ['gains(8.00, 4.69, 0.31, 0.00, 0.00)', 'enabled(true)']);
    expect(eqB.calls, eqA.calls);
  });

  // WI-043 session 2, owner decisions 2026-12-02.
  group('during a fade', () {
    Future<void> fading() async {
      await handler.setCrossfade(fade);
      await playNearEnd();
      await timers.elapse(const Duration(milliseconds: 3900) + s);
      expect(handler.mediaItem.value, items[1]);
    }

    test('next: song 3 at once; song 1 goes silent in 150 ms', () async {
      await fading();
      await handler.skipToNext();
      expect(handler.mediaItem.value, items[2]);
      expect(handler.playbackState.value.queueIndex, 2);
      expect(handler.playbackState.value.playing, isTrue);
      expect(a.snapshot.playing, isTrue);
      await timers.elapse(CrossfadeEngine.cutRamp);
      expect(a.snapshot.playing, isFalse);
      expect(a.volume, 0);
      expect(b.volume, 1);
    });

    test('previous: applies to the incoming song (song 1 from its start, '
        'on the incoming player)', () async {
      await fading();
      await handler.skipToPrevious();
      expect(handler.mediaItem.value, items[0]);
      expect(b.snapshot.index, 0);
      expect(b.position, Duration.zero);
      await timers.elapse(CrossfadeEngine.cutRamp);
      expect(a.snapshot.playing, isFalse);
    });

    test('pause pauses both; play goes on with the fade', () async {
      await fading();
      await handler.pause();
      expect(handler.playbackState.value.playing, isFalse);
      expect(a.snapshot.playing, isFalse);
      expect(b.snapshot.playing, isFalse);
      await timers.elapse(s * 10);
      await handler.play();
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.mediaItem.value, items[1]);
      expect(a.snapshot.playing, isTrue);
      await timers.elapse(s * 5);
      expect(a.snapshot.playing, isFalse, reason: 'the fade is over');
      expect(b.volume, 1);
    });

    test('removing the incoming song (the current one): song 1 is current '
        'again, then fades into song 3', () async {
      await fading();
      await handler.removeQueueItemAt(1);
      expect(handler.queue.value, [items[0], items[2]]);
      expect(handler.mediaItem.value, items[0]);
      expect(handler.playbackState.value.queueIndex, 0);
      await timers.elapse(CrossfadeEngine.cutRamp);
      expect(handler.mediaItem.value, items[2], reason: 'a fresh fade');
      expect(handler.playbackState.value.queueIndex, 1);
    });

    test('other edits leave the fade alone', () async {
      await fading();
      await handler.playNext([item(4)]);
      await handler.removeQueueItemAt(3);
      expect(handler.mediaItem.value, items[1]);
      expect(a.snapshot.playing, isTrue);
      expect(a.volume, closeTo(0.96593, 1e-5));
      await timers.elapse(s * 5);
      expect(a.snapshot.playing, isFalse);
      expect(handler.mediaItem.value, items[1]);
    });

    // WI-044 session 1: the follow-up from WI-043 (output and audio focus).
    test('a call (transient focus loss) pauses both players; the fade goes '
        'on after it', () async {
      await fading();
      expect(a.snapshot.playing, isTrue, reason: 'song 1 is fading out');
      focus.interrupt(InterruptionKind.pause, begin: true);
      await pumpEventQueue();
      expect(handler.playbackState.value.playing, isFalse);
      expect(a.snapshot.playing, isFalse, reason: 'the outgoing song');
      expect(b.snapshot.playing, isFalse, reason: 'the incoming song');
      await timers.elapse(s * 10);
      expect(a.snapshot.playing, isFalse);
      expect(b.snapshot.playing, isFalse);

      focus.interrupt(InterruptionKind.pause, begin: false);
      await pumpEventQueue();
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.mediaItem.value, items[1]);
      expect(a.snapshot.playing, isTrue, reason: 'the fade resumes');
      await timers.elapse(s * 5);
      expect(a.snapshot.playing, isFalse, reason: 'the fade is over');
      expect(b.volume, 1);
    });

    test('headphones unplugged or Bluetooth gone (becoming noisy) pauses '
        'both players', () async {
      await fading();
      focus.unplug();
      await pumpEventQueue();
      expect(handler.playbackState.value.playing, isFalse);
      expect(a.snapshot.playing, isFalse, reason: 'the outgoing song');
      expect(b.snapshot.playing, isFalse, reason: 'the incoming song');
      await timers.elapse(s * 10);
      expect(a.snapshot.playing, isFalse);
      expect(b.snapshot.playing, isFalse);
      expect(handler.mediaItem.value, items[1]);
    });

    test('outside a fade the current song still cannot be removed', () async {
      await handler.setCrossfade(fade);
      await playNearEnd();
      expect(() => handler.removeQueueItemAt(0), throwsArgumentError);
    });
  });

  group('same album with gapless on', () {
    MediaItem track(int n, {String album = 'ms-album:7'}) => item(n).copyWith(
      extras: {
        ...item(n).extras!,
        OffbeatMediaItems.albumIdKey: album,
        OffbeatMediaItems.trackNumberKey: n,
      },
    );

    Future<void> playAlbum(List<MediaItem> tracks) async {
      await handler.setCrossfade(fade);
      await handler.setQueue(tracks);
      a.position = const Duration(minutes: 2, seconds: 50);
      await handler.play();
      await timers.elapse(s * 5);
    }

    test('consecutive tracks: no crossfade (gapless)', () async {
      await playAlbum([track(1), track(2), track(3)]);
      expect(handler.mediaItem.value?.id, 'ms:1');
      expect(b.calls.where((c) => c == 'play'), isEmpty);
    });

    test('gapless off: they crossfade', () async {
      await handler.setGapless(false);
      await playAlbum([track(1), track(2), track(3)]);
      expect(handler.mediaItem.value?.id, 'ms:2');
    });

    test('another album: they crossfade', () async {
      await playAlbum([track(1), track(2, album: 'ms-album:8')]);
      expect(handler.mediaItem.value?.id, 'ms:2');
    });

    test('a track number skipped: they crossfade', () async {
      await playAlbum([track(1), track(3)]);
      expect(handler.mediaItem.value?.id, 'ms:3');
    });

    test('turning gapless off near the end lets the fade run', () async {
      await playAlbum([track(1), track(2)]);
      expect(handler.mediaItem.value?.id, 'ms:1');
      await handler.setGapless(false);
      await pumpEventQueue();
      expect(handler.mediaItem.value?.id, 'ms:2');
    });
  });

  test('dispose releases both players', () async {
    await handler.dispose();
    expect(a.disposed, isTrue);
    expect(b.disposed, isTrue);
  });
}
