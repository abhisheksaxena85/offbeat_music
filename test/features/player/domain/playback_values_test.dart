import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/playback_progress.dart';
import 'package:offbeat_music/features/player/domain/playback_status.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';

void main() {
  group('PlaybackProgress.estimate', () {
    final at = DateTime.utc(2026, 12, 1, 9);
    const start = Duration(seconds: 30);

    test('moves on with the clock only while advancing', () {
      final later = at.add(const Duration(milliseconds: 1500));
      expect(
        PlaybackProgress.estimate(
          updatePosition: start,
          updateTime: at,
          now: later,
          advancing: true,
        ),
        const Duration(seconds: 31, milliseconds: 500),
      );
      expect(
        PlaybackProgress.estimate(
          updatePosition: start,
          updateTime: at,
          now: later,
          advancing: false,
        ),
        start,
      );
    });

    test('at the given speed', () {
      expect(
        PlaybackProgress.estimate(
          updatePosition: start,
          updateTime: at,
          now: at.add(const Duration(seconds: 2)),
          advancing: true,
          speed: 1.5,
        ),
        const Duration(seconds: 33),
      );
    });

    test('stays between zero and the length; a clock behind the update '
        'time does not move it back', () {
      expect(
        PlaybackProgress.estimate(
          updatePosition: const Duration(minutes: 2, seconds: 59),
          updateTime: at,
          now: at.add(const Duration(seconds: 5)),
          advancing: true,
          duration: const Duration(minutes: 3),
        ),
        const Duration(minutes: 3),
      );
      expect(
        PlaybackProgress.estimate(
          updatePosition: start,
          updateTime: at,
          now: at.subtract(const Duration(seconds: 1)),
          advancing: true,
        ),
        start,
      );
      expect(
        PlaybackProgress.estimate(
          updatePosition: const Duration(seconds: -1),
          updateTime: at,
          now: at,
          advancing: false,
        ),
        Duration.zero,
      );
    });
  });

  test('PlaybackProgress.fraction', () {
    expect(
      const PlaybackProgress(
        position: Duration(seconds: 45),
        duration: Duration(minutes: 3),
      ).fraction,
      0.25,
    );
    expect(
      const PlaybackProgress(position: Duration(seconds: 4)).fraction,
      isNull,
    );
    expect(const PlaybackProgress(duration: Duration.zero).fraction, isNull);
    expect(PlaybackProgress.none.position, Duration.zero);
  });

  test('the UI tick is well below a second and above a frame', () {
    expect(
      PlaybackProgress.uiTick,
      lessThanOrEqualTo(const Duration(milliseconds: 250)),
    );
    expect(
      PlaybackProgress.uiTick,
      greaterThan(const Duration(milliseconds: 17)),
    );
  });

  group('PlaybackStatus', () {
    test('equal by value', () {
      expect(
        const PlaybackStatus(playing: true, phase: PlayerPhase.ready),
        const PlaybackStatus(playing: true, phase: PlayerPhase.ready),
      );
      expect(
        const PlaybackStatus(phase: PlayerPhase.error, errorMessage: 'a'),
        isNot(
          const PlaybackStatus(phase: PlayerPhase.error, errorMessage: 'b'),
        ),
      );
    });

    test('waiting and the play / pause button', () {
      expect(
        const PlaybackStatus(phase: PlayerPhase.loading).isWaiting,
        isTrue,
      );
      expect(
        const PlaybackStatus(phase: PlayerPhase.buffering).isWaiting,
        isTrue,
      );
      expect(const PlaybackStatus(phase: PlayerPhase.ready).isWaiting, isFalse);
      expect(
        const PlaybackStatus(
          playing: true,
          phase: PlayerPhase.buffering,
        ).showsPause,
        isTrue,
      );
      for (final phase in [PlayerPhase.completed, PlayerPhase.error]) {
        expect(
          PlaybackStatus(playing: true, phase: phase).showsPause,
          isFalse,
          reason: '$phase',
        );
      }
      expect(PlaybackStatus.idle.showsPause, isFalse);
    });
  });

  test('RepeatMode.next: off → all → one → off', () {
    expect(RepeatMode.off.next, RepeatMode.all);
    expect(RepeatMode.all.next, RepeatMode.one);
    expect(RepeatMode.one.next, RepeatMode.off);
  });
}
