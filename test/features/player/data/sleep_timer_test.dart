// WI-038 AC1: the sleep timer through the handler that owns it
// (`OffbeatAudioHandler.sleepTimer`), on the fake engine and a fake clock:
// presets, end of track (by time, on a move to the next track, at the end
// of the queue, with repeat one, after a seek), the fade-out ramp (also
// with ducking), cancel, replacing a timer, and running on while the app
// is in the background.
import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/sleep_timer.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';
import 'package:offbeat_music/features/player/domain/sleep_timer_state.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';
import 'offbeat_audio_handler_test.dart' show item;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePlaybackEngine engine;
  late FakeAudioFocus focus;
  late FakeTimers timers;
  late OffbeatAudioHandler handler;
  final start = DateTime.utc(2026, 12, 2, 22);
  DateTime now() => start.add(timers.now);

  SleepTimer timer() => handler.sleepTimer;
  bool playing() => engine.snapshot.playing;

  setUp(() async {
    engine = FakePlaybackEngine();
    focus = FakeAudioFocus();
    timers = FakeTimers();
    engine.now = now;
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: focus,
      preferences: FakeInterruptionPreferences(),
      timer: timers.start,
      now: now,
    );
    await handler.updateQueue([item(1), item(2), item(3)]);
    await handler.play();
    engine.calls.clear();
  });

  tearDown(() async {
    if (!engine.disposed) await handler.dispose();
  });

  group('presets', () {
    for (final minutes in const [15, 30, 45, 60, 90, 120]) {
      test('$minutes min: plays on until then, then pauses and turns '
          'off', () async {
        final length = Duration(minutes: minutes);
        timer().start(length);
        expect(
          timer().state,
          SleepTimerCountdown(endsAt: now().add(length), length: length),
        );

        await timers.elapse(length - const Duration(seconds: 1));
        expect(playing(), isTrue);
        expect(
          (timer().state as SleepTimerCountdown).remainingAt(now()),
          const Duration(seconds: 1),
        );

        await timers.elapse(const Duration(seconds: 1));
        expect(playing(), isFalse);
        expect(timer().state, const SleepTimerOff());
        expect(engine.calls, ['pause'], reason: 'no volume change');
        expect(engine.volume, 1);
      });
    }

    test('the states stream reports each change', () async {
      final seen = <SleepTimerState>[];
      final sub = timer().states.listen(seen.add);
      timer().start(const Duration(minutes: 15));
      await timers.elapse(const Duration(minutes: 15));
      await sub.cancel();
      expect(seen, [isA<SleepTimerCountdown>(), const SleepTimerOff()]);
    });

    test('a new timer replaces the running one', () async {
      timer().start(const Duration(minutes: 15));
      timer().start(const Duration(minutes: 30));
      await timers.elapse(const Duration(minutes: 20));
      expect(playing(), isTrue, reason: 'the 15 min timer is gone');
      await timers.elapse(const Duration(minutes: 10));
      expect(playing(), isFalse);
    });

    test('a length of zero is refused', () {
      expect(() => timer().start(Duration.zero), throwsArgumentError);
      expect(timer().state, const SleepTimerOff());
    });
  });

  group('fade-out', () {
    test('the volume stays full until the last 30 s, then goes down in '
        'steps to nothing; after the pause it is full again', () async {
      timer().start(const Duration(minutes: 2), fadeOut: true);
      await timers.elapse(const Duration(seconds: 89));
      expect(engine.volume, 1);

      await timers.elapse(const Duration(seconds: 1)); // 30 s left
      expect(engine.volume, closeTo(1, 1e-9));
      await timers.elapse(const Duration(seconds: 15)); // 15 s left
      expect(engine.volume, closeTo(0.5, 1e-9));
      await timers.elapse(const Duration(seconds: 12)); // 3 s left
      expect(engine.volume, closeTo(0.1, 1e-9));
      expect(playing(), isTrue);

      final ramp = [
        for (final call in engine.calls)
          if (call.startsWith('setVolume')) call,
      ];
      expect(ramp.length, greaterThanOrEqualTo(50), reason: 'every 0.5 s');

      await timers.elapse(const Duration(seconds: 3));
      expect(playing(), isFalse);
      expect(engine.volume, 1);
      expect(engine.calls.lastWhere((c) => c != 'pause'), 'setVolume(1.0)');
      expect(engine.calls.indexOf('pause'), lessThan(engine.calls.length - 1));
      expect(timer().state, const SleepTimerOff());
    });

    test('a timer shorter than 30 s fades from its start', () async {
      timer().start(const Duration(seconds: 10), fadeOut: true);
      await Future<void>.delayed(Duration.zero);
      expect(engine.volume, closeTo(10 / 30, 1e-9));
      await timers.elapse(const Duration(seconds: 10));
      expect(playing(), isFalse);
      expect(engine.volume, 1);
    });

    test('ducking during the fade lowers it further and lifts back to the '
        'fade level', () async {
      timer().start(const Duration(seconds: 60), fadeOut: true);
      await timers.elapse(const Duration(seconds: 45)); // 15 s left: 0.5
      focus.interrupt(InterruptionKind.duck, begin: true);
      await Future<void>.delayed(Duration.zero);
      expect(
        engine.volume,
        closeTo(0.5 * OffbeatAudioHandler.duckedVolume, 1e-9),
      );
      focus.interrupt(InterruptionKind.duck, begin: false);
      await Future<void>.delayed(Duration.zero);
      expect(engine.volume, closeTo(0.5, 1e-9));
    });

    test('turning fade-out off while fading brings the volume back and '
        'still pauses on time', () async {
      timer().start(const Duration(seconds: 60), fadeOut: true);
      await timers.elapse(const Duration(seconds: 45));
      expect(engine.volume, closeTo(0.5, 1e-9));
      timer().setFadeOut(false);
      await Future<void>.delayed(Duration.zero);
      expect(engine.volume, 1);
      expect((timer().state as SleepTimerCountdown).fadeOut, isFalse);
      await timers.elapse(const Duration(seconds: 15));
      expect(playing(), isFalse);
    });
  });

  group('cancel', () {
    test('turns the timer off; music plays on', () async {
      timer().start(const Duration(minutes: 15));
      await timers.elapse(const Duration(minutes: 5));
      await timer().cancel();
      expect(timer().state, const SleepTimerOff());
      await timers.elapse(const Duration(hours: 1));
      expect(playing(), isTrue);
      expect(engine.calls, isEmpty);
    });

    test('while fading: the volume goes back to full', () async {
      timer().start(const Duration(seconds: 40), fadeOut: true);
      await timers.elapse(const Duration(seconds: 25)); // 15 s left
      expect(engine.volume, lessThan(1));
      await timer().cancel();
      expect(engine.volume, 1);
      await timers.elapse(const Duration(minutes: 1));
      expect(playing(), isTrue);
    });

    test('end of track: cancelled, the next track plays on', () async {
      timer().stopAtEndOfTrack();
      await timer().cancel();
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.ready,
          index: 1,
          updateTime: now(),
          duration: engine.itemLength,
        ),
      );
      await timers.elapse(const Duration(minutes: 4));
      expect(playing(), isTrue);
    });
  });

  group('end of track', () {
    test('pauses when the track has played to its end (3 min)', () async {
      timer().stopAtEndOfTrack();
      expect(timer().state, const SleepTimerEndOfTrack());
      await timers.elapse(const Duration(minutes: 2, seconds: 59));
      expect(playing(), isTrue);
      await timers.elapse(const Duration(seconds: 1));
      expect(playing(), isFalse);
      expect(timer().state, const SleepTimerOff());
      expect(engine.snapshot.index, 0);
    });

    test('a seek moves the stop: from 2:50, it pauses 10 s later', () async {
      timer().stopAtEndOfTrack();
      await handler.seek(const Duration(minutes: 2, seconds: 50));
      await timers.elapse(const Duration(seconds: 9));
      expect(playing(), isTrue);
      await timers.elapse(const Duration(seconds: 1));
      expect(playing(), isFalse);
    });

    test('paused meanwhile: no stop until it plays again', () async {
      await handler.seek(const Duration(minutes: 2));
      timer().stopAtEndOfTrack();
      await handler.pause();
      await timers.elapse(const Duration(minutes: 5));
      expect(timer().state, const SleepTimerEndOfTrack());
      await handler.play();
      await timers.elapse(const Duration(seconds: 59));
      expect(playing(), isTrue);
      await timers.elapse(const Duration(seconds: 1));
      expect(playing(), isFalse);
    });

    test('the player moved to the next track first: paused there, back at '
        'its start', () async {
      await handler.seek(const Duration(minutes: 2, seconds: 58));
      timer().stopAtEndOfTrack();
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.ready,
          index: 1,
          updatePosition: const Duration(milliseconds: 40),
          updateTime: now(),
          duration: engine.itemLength,
        ),
      );
      await timers.elapse(Duration.zero);
      expect(playing(), isFalse);
      expect(engine.snapshot.index, 1);
      expect(engine.calls, contains('seek(0:00:00.000000, index: null)'));
      expect(timer().state, const SleepTimerOff());
    });

    test('the queue completed: turned off', () async {
      timer().stopAtEndOfTrack();
      engine.push(
        EngineSnapshot(
          processing: EngineProcessing.completed,
          index: 0,
          updateTime: now(),
          duration: engine.itemLength,
        ),
      );
      await timers.elapse(Duration.zero);
      expect(timer().state, const SleepTimerOff());
    });

    test('repeat one: pauses at the end of the track, not later', () async {
      await handler.setRepeatMode(AudioServiceRepeatMode.one);
      timer().stopAtEndOfTrack();
      await timers.elapse(const Duration(minutes: 3));
      expect(playing(), isFalse);
    });

    test('a countdown replaces it, and it replaces a countdown', () async {
      timer().stopAtEndOfTrack();
      timer().start(const Duration(minutes: 10));
      await timers.elapse(const Duration(minutes: 3));
      expect(playing(), isTrue, reason: 'not stopped at the track end');
      timer().stopAtEndOfTrack();
      expect(timer().state, const SleepTimerEndOfTrack());
    });
  });

  test('keeps running with the app in the background: it belongs to the '
      'handler, not to a screen', () async {
    timer().start(const Duration(minutes: 30));
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await timers.elapse(const Duration(minutes: 30));
    expect(playing(), isFalse);
    expect(timer().state, const SleepTimerOff());
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}
