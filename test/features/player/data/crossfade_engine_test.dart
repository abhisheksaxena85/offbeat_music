// WI-043 session 1: the dual-player crossfade on fake players — preload
// next, equal-power ramp timing, the hand-over, copies of the queue and
// modes, effects on both players.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/crossfade_engine.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/loudness.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';

import '../support/fake_device_equalizer.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_timers.dart';

final class FakeDeviceLoudness implements DeviceLoudness {
  final boosts = <double>[];

  @override
  Future<void> setBoost(double db) async => boosts.add(db);
}

List<Uri> songs(int count) => [
  for (var i = 0; i < count; i++)
    Uri.parse('content://media/external/audio/${i + 1}'),
];

void main() {
  const fade = Duration(seconds: 6);
  const ms = Duration(milliseconds: 1);
  const s = Duration(seconds: 1);
  final start = DateTime(2026, 12, 2, 12);

  late FakeTimers timers;
  late FakePlaybackEngine a;
  late FakePlaybackEngine b;
  late FakeDeviceEqualizer eqA;
  late FakeDeviceEqualizer eqB;
  late FakeDeviceLoudness loudA;
  late FakeDeviceLoudness loudB;
  late CrossfadeEngine engine;

  DateTime clock() => start.add(timers.now);

  setUp(() {
    timers = FakeTimers();
    a = FakePlaybackEngine()..now = clock;
    b = FakePlaybackEngine()..now = clock;
    eqA = FakeDeviceEqualizer();
    eqB = FakeDeviceEqualizer();
    loudA = FakeDeviceLoudness();
    loudB = FakeDeviceLoudness();
    engine = CrossfadeEngine(
      CrossfadePlayer(a, equalizer: eqA, loudness: loudA),
      CrossfadePlayer(b, equalizer: eqB, loudness: loudB),
      timer: timers.start,
      now: clock,
    );
  });

  tearDown(() async {
    if (!a.disposed) await engine.dispose();
  });

  /// Loads [count] songs at [index] and plays from [at] in it.
  Future<void> playFrom(Duration at, {int count = 3, int index = 0}) async {
    await engine.setSources(songs(count), index: index);
    a.position = at;
    await engine.play();
  }

  group('off (the default)', () {
    test('the second player gets nothing and no fade is timed', () async {
      await engine.setSpeed(1.25);
      b.calls.clear();
      await playFrom(const Duration(minutes: 2, seconds: 50));
      await timers.elapse(s * 20);
      expect(b.calls, isEmpty);
      expect(b.sources, isEmpty);
      expect(a.volume, 1);
      expect(timers.active, 0);
    });

    test(
      'the active player runs on gaplessly: its advances pass through',
      () async {
        final advances = <int>[];
        engine.autoAdvances.listen(advances.add);
        await playFrom(Duration.zero);
        a.autoAdvance(1);
        expect(advances, [1]);
        expect(engine.snapshot.index, 1);
      },
    );
  });

  group('preload next', () {
    test('on: the standby holds the queue, paused at the next item', () async {
      await engine.setSources(songs(3));
      await engine.setLength(fade);
      expect(b.sources, a.sources);
      expect(b.snapshot.index, 1);
      expect(b.snapshot.playing, isFalse);
      expect(b.position, Duration.zero);
    });

    test('follows the active item; off empties the standby', () async {
      await engine.setLength(fade);
      await engine.setSources(songs(4));
      expect(b.snapshot.index, 1);
      await engine.seek(Duration.zero, index: 2);
      await pumpEventQueue();
      expect(b.snapshot.index, 3);
      await engine.setLength(null);
      expect(b.sources, isEmpty);
      expect(engine.length, isNull);
    });

    test('nothing after the last item with repeat off; the first with '
        'repeat all; none with repeat one', () async {
      await engine.setLength(fade);
      await engine.setSources(songs(3), index: 2);
      final waitingAt = b.snapshot.index;
      await playFrom(const Duration(minutes: 2, seconds: 50), index: 2);
      await timers.elapse(s * 20);
      expect(b.snapshot.playing, isFalse, reason: 'no fade after the last');
      expect(b.snapshot.index, waitingAt);

      await engine.setRepeat(EngineRepeat.all);
      expect(b.repeat, EngineRepeat.all);
      expect(b.snapshot.index, 0);

      await engine.setRepeat(EngineRepeat.one);
      await engine.seek(const Duration(minutes: 2, seconds: 50));
      await timers.elapse(s * 20);
      expect(b.snapshot.playing, isFalse, reason: 'repeat one never fades');
    });

    test('shuffle: the standby gets the same play order', () async {
      await engine.setLength(fade);
      await engine.setSources(songs(4));
      await engine.setShuffle(true);
      expect(a.playOrder, [0, 3, 2, 1]);
      expect(b.shuffle, isTrue);
      expect(b.playOrder, a.playOrder);
      expect(b.snapshot.index, 3);
    });

    test(
      'queue edits are copied; a removed next item moves the standby',
      () async {
        await engine.setLength(fade);
        await engine.setSources(songs(4));
        await engine.insertSources(1, songs(1));
        expect(b.sources, a.sources);
        expect(b.snapshot.index, 1);
        await engine.removeSources(1, 2);
        expect(b.sources, a.sources);
        expect(b.snapshot.index, 1);
        await engine.moveSource(3, 1);
        expect(b.sources, a.sources);
        expect(b.snapshot.index, 1);
        expect(b.sources[1], a.sources[1]);
      },
    );

    test('a next item the standby cannot load: no fade into it', () async {
      b.missing = {1};
      await engine.setLength(fade);
      await playFrom(const Duration(minutes: 2, seconds: 50));
      await timers.elapse(s * 20);
      expect(b.calls.where((c) => c == 'play'), isEmpty);
      expect(engine.fading, isFalse);
    });
  });

  group('ramp timing', () {
    test('6 s fade: starts 6.1 s before the end, equal power, hand-over at '
        'the start', () async {
      final states = <EngineSnapshot>[];
      final advances = <int>[];
      engine.snapshots.listen(states.add);
      engine.autoAdvances.listen(advances.add);
      await engine.setLength(fade);
      await playFrom(const Duration(minutes: 2, seconds: 50));

      // 10 s left: the fade is due in 3.9 s.
      await timers.elapse(const Duration(milliseconds: 3899));
      expect(engine.fading, isFalse);
      expect(b.snapshot.playing, isFalse);
      expect(engine.snapshot.index, 0);

      await timers.elapse(ms);
      expect(engine.fading, isTrue);
      expect(b.calls.sublist(b.calls.length - 2), ['setVolume(0.0)', 'play']);
      expect(b.snapshot.playing, isTrue);
      expect(a.snapshot.playing, isTrue);
      expect(a.volume, 1);
      // Hand-over: state, position and index are the incoming player's.
      expect(engine.snapshot, b.snapshot);
      expect(engine.snapshot.index, 1);
      expect(states.last.index, 1);
      expect(states.last.playing, isTrue);
      expect(states.last.updatePosition, Duration.zero);

      await timers.elapse(s);
      expect(a.volume, closeTo(0.96593, 1e-5)); // cos(π/12)
      expect(b.volume, closeTo(0.25882, 1e-5)); // sin(π/12)

      await timers.elapse(s * 2);
      expect(a.volume, closeTo(0.70711, 1e-5));
      expect(b.volume, closeTo(0.70711, 1e-5));

      await timers.elapse(s * 3 - ms);
      expect(engine.fading, isTrue);
      expect(a.snapshot.playing, isTrue);

      await timers.elapse(ms);
      expect(engine.fading, isFalse);
      expect(b.volume, 1);
      expect(a.volume, 0);
      expect(a.snapshot.playing, isFalse);
      // The outgoing player is the standby now, at the item after.
      expect(a.snapshot.index, 2);
      expect(a.position, Duration.zero);
      expect(advances, isEmpty, reason: 'a fade is not an auto advance');
    });

    test('the volume moves every 50 ms', () async {
      await engine.setLength(fade);
      await playFrom(const Duration(minutes: 2, seconds: 50));
      await timers.elapse(const Duration(milliseconds: 3900));
      b.calls.clear();
      await timers.elapse(const Duration(milliseconds: 500));
      expect(b.calls.where((c) => c.startsWith('setVolume')), hasLength(10));
    });

    test('at 2× the fade starts 12.2 s of song before the end and lasts '
        '6 s', () async {
      await engine.setLength(fade);
      await engine.setSpeed(2);
      expect(b.speed, 2, reason: 'the incoming song plays at the same speed');
      // 20 s of song left = 10 s.
      await playFrom(const Duration(minutes: 2, seconds: 40));
      await timers.elapse(const Duration(milliseconds: 3899));
      expect(engine.fading, isFalse);
      await timers.elapse(ms);
      expect(engine.fading, isTrue);
      await timers.elapse(s * 6 - ms);
      expect(engine.fading, isTrue);
      await timers.elapse(ms);
      expect(engine.fading, isFalse);
    });

    test('a short song fades over half its length', () async {
      a.itemLength = s * 8; // Song 1 on a; song 2 (on b) is 3 minutes.
      await engine.setLength(fade);
      await playFrom(Duration.zero);
      await timers.elapse(const Duration(milliseconds: 3899));
      expect(engine.fading, isFalse);
      await timers.elapse(ms);
      expect(engine.fading, isTrue);
      await timers.elapse(s * 2);
      expect(a.volume, closeTo(0.70711, 1e-5));
      await timers.elapse(s * 2);
      expect(engine.fading, isFalse);
    });

    test('12 s, the longest fade, and the next song fades into the one '
        'after (players swap back)', () async {
      await engine.setLength(s * 30);
      expect(engine.length, s * 12);
      await playFrom(const Duration(minutes: 2, seconds: 40));
      await timers.elapse(const Duration(milliseconds: 7900));
      expect(engine.fading, isTrue);
      await timers.elapse(s * 12);
      expect(engine.fading, isFalse);
      expect(engine.snapshot.index, 1);

      // Song 2 (on b) near its end: back to a, which waits at song 3.
      b.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.ready,
          index: 1,
          updatePosition: const Duration(minutes: 2, seconds: 40),
          updateTime: clock(),
          duration: const Duration(minutes: 3),
        ),
      );
      await timers.elapse(const Duration(milliseconds: 7900));
      expect(engine.fading, isTrue);
      expect(engine.snapshot.index, 2);
      expect(a.snapshot.playing, isTrue);
      await timers.elapse(s * 12);
      expect(b.snapshot.playing, isFalse);
      expect(a.volume, 1);
    });

    test('a seek near the end fades at once over the time left', () async {
      await engine.setLength(fade);
      await playFrom(Duration.zero);
      a.position = const Duration(minutes: 2, seconds: 57);
      await engine.seek(a.position);
      await pumpEventQueue();
      expect(engine.fading, isTrue);
      await timers.elapse(const Duration(milliseconds: 2900));
      expect(engine.fading, isFalse);
    });
  });

  // WI-043 session 2, owner decisions 2026-12-02. Song 1 (on a) plays from
  // 10 s before its end; its fade starts 3.9 s later, song 2 on b.
  group('during a fade', () {
    const cut = CrossfadeEngine.cutRamp;

    Future<void> fadeFor(Duration into, {int count = 4}) async {
      await engine.setLength(fade);
      await playFrom(const Duration(minutes: 2, seconds: 50), count: count);
      await timers.elapse(const Duration(milliseconds: 3900) + into);
      expect(engine.fading, isTrue);
    }

    group('skip, seek, pick: the fade ends at once', () {
      test('next: the outgoing song goes silent over 150 ms (equal power), '
          'the incoming one comes up to full and moves on', () async {
        await fadeFor(s * 3); // Halfway: both at 0.70711.
        await engine.seek(Duration.zero, index: 2);
        expect(engine.fading, isFalse);
        expect(engine.snapshot.index, 2, reason: 'the incoming player moved');
        expect(b.snapshot.index, 2);
        expect(a.snapshot.index, 0, reason: 'song 1 still plays out');
        expect(a.snapshot.playing, isTrue);

        await timers.elapse(ms * 50);
        expect(a.volume, closeTo(0.70711 * 0.86603, 1e-5)); // × cos(π/6)
        expect(b.volume, closeTo(0.70711 + 0.29289 * 0.5, 1e-5)); // sin(π/6)
        await timers.elapse(ms * 50);
        expect(a.volume, closeTo(0.70711 * 0.5, 1e-5));
        expect(a.snapshot.playing, isTrue);
        await timers.elapse(ms * 50);
        expect(a.volume, 0);
        expect(a.snapshot.playing, isFalse);
        expect(b.volume, 1);
        expect(b.snapshot.playing, isTrue);
        // Free again, a waits at the item after the new current one.
        expect(a.snapshot.index, 3);
        expect(a.calls.where((c) => c.startsWith('setSources')), hasLength(1));
      });

      test('a seek in the incoming song: the same cut', () async {
        await fadeFor(s);
        await engine.seek(const Duration(minutes: 1));
        expect(engine.fading, isFalse);
        expect(b.snapshot.index, 1);
        expect(b.position, const Duration(minutes: 1));
        await timers.elapse(cut);
        expect(a.snapshot.playing, isFalse);
        expect(a.volume, 0);
        expect(b.volume, 1);
        expect(a.snapshot.index, 2);
      });

      test('picking a song (a new queue): the same cut; the freed player '
          'gets the new queue once silent', () async {
        await fadeFor(s * 2);
        await engine.setSources(songs(6), index: 4);
        expect(engine.fading, isFalse);
        expect(b.sources, hasLength(6));
        expect(a.snapshot.playing, isTrue, reason: 'going silent first');
        expect(a.sources, hasLength(4));
        await timers.elapse(cut);
        expect(a.snapshot.playing, isFalse);
        expect(a.sources, b.sources);
        expect(a.snapshot.index, 5);
      });

      test('stop and crossfade off cut the same way', () async {
        await fadeFor(s);
        await engine.stop();
        expect(engine.fading, isFalse);
        expect(a.snapshot.playing, isTrue);
        await timers.elapse(cut);
        expect(a.snapshot.playing, isFalse);
        expect(a.volume, 0);

        await engine.seek(const Duration(minutes: 2, seconds: 50), index: 2);
        await engine.play();
        await timers.elapse(const Duration(milliseconds: 3900) + s);
        expect(engine.fading, isTrue);
        await engine.setLength(null);
        expect(engine.fading, isFalse);
        await timers.elapse(cut);
        expect(engine.length, isNull);
        expect(b.snapshot.playing, isFalse);
        expect(b.sources, isEmpty, reason: 'emptied once silent');
        expect(a.volume, 1);
      });
    });

    group('pause and play', () {
      test(
        'pause pauses both and holds the fade; play goes on from there',
        () async {
          await fadeFor(s * 2); // A third: out cos(π/6), in sin(π/6).
          await engine.pause();
          expect(engine.fading, isTrue);
          expect(a.snapshot.playing, isFalse);
          expect(b.snapshot.playing, isFalse);
          expect(a.volume, closeTo(0.86603, 1e-5));
          expect(b.volume, closeTo(0.5, 1e-5));

          await timers.elapse(s * 30);
          expect(engine.fading, isTrue);
          expect(a.volume, closeTo(0.86603, 1e-5));
          expect(b.volume, closeTo(0.5, 1e-5));

          await engine.play();
          expect(a.snapshot.playing, isTrue);
          expect(b.snapshot.playing, isTrue);
          await timers.elapse(s);
          expect(a.volume, closeTo(0.70711, 1e-5));
          expect(b.volume, closeTo(0.70711, 1e-5));
          await timers.elapse(s * 3 - ms);
          expect(engine.fading, isTrue, reason: '6 s of fading in all');
          await timers.elapse(ms);
          expect(engine.fading, isFalse);
          expect(a.snapshot.playing, isFalse);
          expect(b.volume, 1);
        },
      );

      test('a skip while the fade is paused ends it; nothing plays', () async {
        await fadeFor(s * 2);
        await engine.pause();
        await engine.seek(Duration.zero, index: 3);
        expect(engine.fading, isFalse);
        await timers.elapse(cut);
        expect(a.volume, 0);
        expect(a.snapshot.playing, isFalse);
        expect(b.snapshot.playing, isFalse);
        expect(b.snapshot.index, 3);
        expect(b.volume, 1);
      });
    });

    group('queue edits', () {
      test(
        'edits elsewhere leave the fade alone and reach both players',
        () async {
          await fadeFor(s, count: 5);
          await engine.insertSources(2, songs(1)); // Play next.
          await engine.insertSources(0, songs(1)); // Before song 1.
          expect(engine.fading, isTrue);
          expect(engine.snapshot.index, 2);
          expect(a.snapshot.index, 1, reason: 'song 1 moved with the edit');
          expect(a.snapshot.playing, isTrue);
          await engine.moveSource(6, 4);
          await engine.removeSources(5, 6);
          await engine.setShuffle(true);
          await engine.setShuffle(false);
          expect(engine.fading, isTrue);
          expect(a.sources, b.sources);
          expect(a.volume, closeTo(0.96593, 1e-5), reason: 'not cut');

          await timers.elapse(s * 5);
          expect(engine.fading, isFalse);
          expect(a.snapshot.playing, isFalse);
          expect(b.volume, 1);
          expect(a.snapshot.index, 3, reason: 'preloaded: after song 2');
        },
      );

      test('removing the incoming song cancels the fade: the outgoing one '
          'comes back, the new next song follows with a fresh fade', () async {
        await fadeFor(s); // Song 1 has 5.1 s left.
        final before = a.volume;
        await engine.removeSources(1, 2);
        expect(engine.fading, isFalse);
        expect(engine.canRevertFade, isFalse);
        expect(engine.snapshot, a.snapshot);
        expect(engine.snapshot.index, 0);
        expect(a.sources, hasLength(3));

        await timers.elapse(ms * 50);
        expect(a.volume, greaterThan(before));
        expect(a.volume, lessThan(1));
        expect(b.volume, lessThan(0.25882));
        await timers.elapse(ms * 100);
        expect(a.volume, 1);
        expect(a.snapshot.playing, isTrue);
        // b went silent, got the edited queue and waits at the new next
        // song; 4.95 s are left: a fresh fade into it starts at once.
        expect(b.sources, a.sources);
        expect(engine.fading, isTrue);
        expect(engine.snapshot.index, 1);
        expect(engine.snapshot, b.snapshot);
        expect(b.position, Duration.zero);
        await timers.elapse(const Duration(milliseconds: 4850));
        expect(engine.fading, isFalse);
        expect(b.volume, 1);
      });

      test('moving the incoming song cancels the fade too', () async {
        await fadeFor(s * 3);
        await engine.moveSource(1, 3);
        expect(engine.fading, isFalse);
        expect(engine.snapshot.index, 0);
        await timers.elapse(cut);
        expect(a.volume, 1);
        expect(b.sources, a.sources);
        // 2.95 s left: the fresh fade into song 3 runs at once.
        expect(engine.fading, isTrue);
        expect(engine.snapshot.index, 1);
        expect(b.sources[1], songs(4)[2]);
      });

      test('removing the outgoing song: it fades out as planned, its player '
          'is loaded again afterwards', () async {
        await fadeFor(s);
        await engine.removeSources(0, 1);
        expect(engine.fading, isTrue);
        expect(engine.canRevertFade, isFalse);
        expect(engine.snapshot.index, 0);
        expect(a.sources, hasLength(4), reason: 'still playing song 1 out');
        expect(a.snapshot.playing, isTrue);
        await timers.elapse(s * 5);
        expect(engine.fading, isFalse);
        expect(a.snapshot.playing, isFalse);
        expect(a.sources, b.sources);
        expect(a.snapshot.index, 1);
      });
    });
  });

  group('same album with gapless on', () {
    test('no fade into the next track; it runs in gaplessly; the next pair '
        'fades', () async {
      engine.gaplessBetween = (from, to) => from == 0 && to == 1;
      final advances = <int>[];
      engine.autoAdvances.listen(advances.add);
      await engine.setLength(fade);
      await playFrom(const Duration(minutes: 2, seconds: 50));
      await timers.elapse(s * 20);
      expect(engine.fading, isFalse);
      expect(b.calls.where((c) => c == 'play'), isEmpty);

      a.autoAdvance(1);
      await pumpEventQueue();
      expect(advances, [1]);
      expect(engine.snapshot.index, 1);
      expect(b.snapshot.index, 2, reason: 'preloaded: the item after');

      a.position = const Duration(minutes: 2, seconds: 50);
      await engine.seek(a.position);
      await timers.elapse(const Duration(milliseconds: 3900));
      expect(engine.fading, isTrue);
      expect(engine.snapshot.index, 2);
    });
  });

  group('the same sound on both players', () {
    test('volume: the incoming player starts from the outgoing level, the '
        'outgoing keeps its own through the fade', () async {
      await engine.setLength(fade);
      await playFrom(const Duration(minutes: 2, seconds: 50));
      await engine.setVolume(0.5);
      expect(a.volume, 0.5);
      await timers.elapse(const Duration(milliseconds: 3900));
      expect(engine.fading, isTrue);
      // The handler sets the incoming song's gain after the hand-over.
      await engine.setVolume(0.8);
      expect(b.volume, 0, reason: 'scaled by the ramp (0 at its start)');
      await timers.elapse(s * 3);
      expect(a.volume, closeTo(0.5 * 0.70711, 1e-5));
      expect(b.volume, closeTo(0.8 * 0.70711, 1e-5));
      await timers.elapse(s * 3);
      expect(b.volume, closeTo(0.8, 1e-12));
    });

    test(
      'a level the handler does not change carries over unchanged',
      () async {
        await engine.setLength(fade);
        await playFrom(const Duration(minutes: 2, seconds: 50));
        await engine.setVolume(0.6);
        await timers.elapse(const Duration(milliseconds: 3900) + s * 6);
        expect(b.volume, closeTo(0.6, 1e-12));
      },
    );

    test('loudness boost: to the active player; at the hand-over the '
        'incoming one gets the last boost', () async {
      final loudness = engine.loudness!;
      await engine.setLength(fade);
      await playFrom(const Duration(minutes: 2, seconds: 50));
      await loudness.setBoost(3);
      expect(loudA.boosts, [3]);
      expect(loudB.boosts, isEmpty);
      await timers.elapse(const Duration(milliseconds: 3900));
      expect(loudB.boosts, [3]);
      await loudness.setBoost(0); // The incoming song's.
      expect(loudB.boosts, [3, 0]);
      expect(loudA.boosts, [3], reason: 'the outgoing song keeps its boost');
    });

    test('equalizer: bands from the first, every change on both', () async {
      final equalizer = engine.equalizer!;
      final info = DeviceEqualizerInfo(
        bands: [DeviceEqBand(60), DeviceEqBand(14000)],
        minDb: -15,
        maxDb: 15,
      );
      eqA.ready(info);
      expect(await equalizer.info, info);
      expect(eqB.infoReads, 0);
      await equalizer.setGains([3, -2]);
      await equalizer.setEnabled(true);
      await pumpEventQueue();
      expect(eqA.calls, ['gains(3.00, -2.00)', 'enabled(true)']);
      expect(eqB.calls, eqA.calls);
    });

    test('equalizer: the second refusing never fails the first; the next '
        'change sends it again', () async {
      final equalizer = engine.equalizer!;
      eqB.refuseWith = StateError('not loaded');
      await equalizer.setGains([1, 1]);
      await equalizer.setEnabled(true);
      await pumpEventQueue();
      expect(eqA.calls, ['gains(1.00, 1.00)', 'enabled(true)']);
      expect(eqB.calls, isEmpty);
      eqB.refuseWith = null;
      await equalizer.setGains([2, 2]);
      await pumpEventQueue();
      expect(eqB.calls, ['gains(2.00, 2.00)', 'enabled(true)']);
    });

    test('speed reaches both players, even while crossfade is off', () async {
      await engine.setSpeed(0.75);
      expect(a.speed, 0.75);
      expect(b.speed, 0.75);
    });
  });

  test('dispose releases both players', () async {
    await engine.dispose();
    expect(a.disposed, isTrue);
    expect(b.disposed, isTrue);
  });
}
