// WI-025 AC3: a play counts after 30 s or half the track, whichever comes
// first, tested at the boundaries.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/play_count_rule.dart';

const ms = Duration(milliseconds: 1);
const us = Duration(microseconds: 1);

void main() {
  group('a track of 60 s or more: 30 s', () {
    for (final length in [
      const Duration(seconds: 60),
      const Duration(minutes: 3, seconds: 42),
      const Duration(hours: 2),
    ]) {
      test('$length', () {
        expect(PlayCountRule.thresholdFor(length), const Duration(seconds: 30));
        expect(
          PlayCountRule.counts(const Duration(seconds: 30) - us, length),
          isFalse,
        );
        expect(
          PlayCountRule.counts(const Duration(seconds: 30), length),
          isTrue,
        );
      });
    }
  });

  group('a track under 60 s: half of it', () {
    test('40 s → 20 s', () {
      const length = Duration(seconds: 40);
      expect(PlayCountRule.thresholdFor(length), const Duration(seconds: 20));
      expect(
        PlayCountRule.counts(const Duration(seconds: 20) - us, length),
        isFalse,
      );
      expect(PlayCountRule.counts(const Duration(seconds: 20), length), isTrue);
    });

    test('59.998 s → 29.999 s (just under 30 s)', () {
      const length = Duration(seconds: 59, milliseconds: 998);
      expect(
        PlayCountRule.thresholdFor(length),
        const Duration(seconds: 29, milliseconds: 999),
      );
      expect(
        PlayCountRule.counts(
          const Duration(seconds: 29, milliseconds: 999),
          length,
        ),
        isTrue,
      );
      expect(
        PlayCountRule.counts(
          const Duration(seconds: 29, milliseconds: 999) - us,
          length,
        ),
        isFalse,
      );
    });

    test('a 1 s jingle → 0.5 s; an odd length rounds down', () {
      expect(
        PlayCountRule.thresholdFor(const Duration(seconds: 1)),
        const Duration(milliseconds: 500),
      );
      expect(
        PlayCountRule.thresholdFor(const Duration(microseconds: 3)),
        const Duration(microseconds: 1),
      );
    });
  });

  test('unknown or zero length: 30 s', () {
    expect(PlayCountRule.thresholdFor(null), const Duration(seconds: 30));
    expect(
      PlayCountRule.thresholdFor(Duration.zero),
      const Duration(seconds: 30),
    );
    expect(
      PlayCountRule.counts(const Duration(seconds: 30) - ms, null),
      isFalse,
    );
    expect(PlayCountRule.counts(const Duration(seconds: 30), null), isTrue);
  });

  test('nothing heard never counts', () {
    expect(
      PlayCountRule.counts(Duration.zero, const Duration(seconds: 1)),
      isFalse,
    );
  });
}
