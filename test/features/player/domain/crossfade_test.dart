// WI-043: the crossfade rules — equal-power curves and when a fade starts.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/crossfade.dart';

void main() {
  const s = Duration(seconds: 1);

  group('curves', () {
    test('equal power: the summed power stays 1 all the way', () {
      for (var i = 0; i <= 20; i++) {
        final t = i / 20;
        final power =
            Crossfade.fadeIn(t) * Crossfade.fadeIn(t) +
            Crossfade.fadeOut(t) * Crossfade.fadeOut(t);
        expect(power, closeTo(1, 1e-12), reason: 't = $t');
      }
    });

    test('in rises 0 → 1 and out falls 1 → 0; both 0.707 half way', () {
      expect(Crossfade.fadeIn(0), 0);
      expect(Crossfade.fadeIn(1), closeTo(1, 1e-12));
      expect(Crossfade.fadeOut(0), 1);
      expect(Crossfade.fadeOut(1), closeTo(0, 1e-12));
      expect(Crossfade.fadeIn(0.5), closeTo(0.70711, 1e-5));
      expect(Crossfade.fadeOut(0.5), closeTo(0.70711, 1e-5));
    });

    test('outside 0…1 (or NaN) is held at the ends', () {
      expect(Crossfade.fadeIn(-1), 0);
      expect(Crossfade.fadeIn(2), closeTo(1, 1e-12));
      expect(Crossfade.fadeOut(double.nan), 1);
    });
  });

  test('length kept within 1–12 s', () {
    expect(Crossfade.clampLength(Duration.zero), s);
    expect(Crossfade.clampLength(s * 6), s * 6);
    expect(Crossfade.clampLength(s * 30), s * 12);
  });

  group('plan', () {
    CrossfadePlan? plan(
      Duration position, {
      Duration duration = const Duration(minutes: 3),
      double speed = 1,
      Duration length = const Duration(seconds: 6),
    }) => Crossfade.plan(
      position: position,
      duration: duration,
      speed: speed,
      length: length,
    );

    test('starts the length + 100 ms before the end', () {
      expect(
        plan(Duration.zero),
        const CrossfadePlan(
          startIn: Duration(minutes: 2, seconds: 53, milliseconds: 900),
          length: Duration(seconds: 6),
        ),
      );
      expect(
        plan(const Duration(minutes: 2, seconds: 50)),
        const CrossfadePlan(
          startIn: Duration(seconds: 3, milliseconds: 900),
          length: Duration(seconds: 6),
        ),
      );
    });

    test('in real time at another speed; the fade keeps its length', () {
      // 20 s of song left at 2× = 10 s.
      expect(
        plan(const Duration(minutes: 2, seconds: 40), speed: 2),
        const CrossfadePlan(
          startIn: Duration(seconds: 3, milliseconds: 900),
          length: Duration(seconds: 6),
        ),
      );
    });

    test('a short song fades over half its length', () {
      expect(
        plan(Duration.zero, duration: s * 8),
        const CrossfadePlan(
          startIn: Duration(seconds: 3, milliseconds: 900),
          length: Duration(seconds: 4),
        ),
      );
      expect(plan(Duration.zero, duration: s), isNull);
    });

    test(
      'past the start (a seek near the end): at once, over what is left',
      () {
        expect(
          plan(const Duration(minutes: 2, seconds: 57)),
          const CrossfadePlan(
            startIn: Duration.zero,
            length: Duration(seconds: 2, milliseconds: 900),
          ),
        );
        expect(plan(const Duration(minutes: 2, seconds: 59)), isNull);
        expect(plan(const Duration(minutes: 4)), isNull);
      },
    );
  });

  group('playsGapless (WI-043 session 2: the same-album rule)', () {
    const three = (album: 'ms-album:7', disc: 1, track: 3);
    bool joins(AlbumPlace? from, AlbumPlace? to, {bool gapless = true}) =>
        Crossfade.playsGapless(gapless: gapless, from: from, to: to);

    test('the next track of the same album and disc, with gapless on', () {
      expect(joins(three, (album: 'ms-album:7', disc: 1, track: 4)), isTrue);
      expect(
        joins(
          (album: 'a', disc: null, track: 1),
          (album: 'a', disc: null, track: 2),
        ),
        isTrue,
      );
    });

    test('gapless off, another album, disc or track, or unknown: a fade', () {
      const four = (album: 'ms-album:7', disc: 1, track: 4);
      expect(joins(three, four, gapless: false), isFalse);
      expect(joins(three, (album: 'ms-album:8', disc: 1, track: 4)), isFalse);
      expect(joins(three, (album: 'ms-album:7', disc: 2, track: 4)), isFalse);
      expect(joins(three, (album: 'ms-album:7', disc: 1, track: 5)), isFalse);
      expect(joins(four, three), isFalse, reason: 'backwards');
      expect(joins(three, three), isFalse);
      expect(joins(null, four), isFalse);
      expect(joins(three, null), isFalse);
    });
  });
}
