import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';
import 'package:offbeat_music/features/player/domain/transport_rules.dart';

void main() {
  group('previousRestarts (3 s)', () {
    test('restarts only once more than 3 s have played', () {
      expect(TransportRules.previousRestartsAfter, const Duration(seconds: 3));
      expect(TransportRules.previousRestarts(Duration.zero), isFalse);
      expect(
        TransportRules.previousRestarts(const Duration(seconds: 3)),
        isFalse,
      );
      expect(
        TransportRules.previousRestarts(
          const Duration(seconds: 3, microseconds: 1),
        ),
        isTrue,
      );
      expect(
        TransportRules.previousRestarts(const Duration(minutes: 4)),
        isTrue,
      );
    });
  });

  group('nextIn / previousIn', () {
    test('step through queue order', () {
      const order = [0, 1, 2];
      expect(TransportRules.nextIn(order, 0), 1);
      expect(TransportRules.nextIn(order, 1), 2);
      expect(TransportRules.previousIn(order, 2), 1);
      expect(TransportRules.previousIn(order, 1), 0);
    });

    test('stop at the ends', () {
      const order = [0, 1, 2];
      expect(TransportRules.nextIn(order, 2), isNull);
      expect(TransportRules.previousIn(order, 0), isNull);
    });

    test('step through a shuffled play order', () {
      const order = [3, 0, 2, 1];
      expect(TransportRules.nextIn(order, 3), 0);
      expect(TransportRules.nextIn(order, 2), 1);
      expect(TransportRules.nextIn(order, 1), isNull);
      expect(TransportRules.previousIn(order, 0), 3);
      expect(TransportRules.previousIn(order, 3), isNull);
    });

    test('an index not in the order, or an empty order, has no neighbours', () {
      expect(TransportRules.nextIn(const [0, 1], 5), isNull);
      expect(TransportRules.previousIn(const [0, 1], 5), isNull);
      expect(TransportRules.nextIn(const [], 0), isNull);
      expect(TransportRules.previousIn(const [], 0), isNull);
    });
  });

  group('wrap (repeat all)', () {
    test('the first follows the last and the last precedes the first', () {
      const order = [3, 0, 2, 1];
      expect(TransportRules.nextIn(order, 1, wrap: true), 3);
      expect(TransportRules.previousIn(order, 3, wrap: true), 1);
      expect(TransportRules.nextIn(order, 0, wrap: true), 2);
      expect(TransportRules.previousIn(order, 2, wrap: true), 0);
    });

    test('a single item wraps onto itself; unknown items stay null', () {
      expect(TransportRules.nextIn(const [0], 0, wrap: true), 0);
      expect(TransportRules.previousIn(const [0], 0, wrap: true), 0);
      expect(TransportRules.nextIn(const [0, 1], 4, wrap: true), isNull);
      expect(TransportRules.nextIn(const [], 0, wrap: true), isNull);
    });

    test('only repeat all wraps skips; repeat one skips as off', () {
      expect(TransportRules.skipsWrap(EngineRepeat.all), isTrue);
      expect(TransportRules.skipsWrap(EngineRepeat.off), isFalse);
      expect(TransportRules.skipsWrap(EngineRepeat.one), isFalse);
    });
  });

  group('upNextIn (WI-025)', () {
    test('the rest of the play order after the current item', () {
      expect(TransportRules.upNextIn(const [0, 1, 2, 3], 1), [2, 3]);
      expect(TransportRules.upNextIn(const [2, 0, 3, 1], 2), [0, 3, 1]);
      expect(TransportRules.upNextIn(const [2, 0, 3, 1], 1), isEmpty);
    });

    test('with wrap (repeat all), the items before it follow', () {
      expect(TransportRules.upNextIn(const [0, 1, 2, 3], 2, wrap: true), [
        3,
        0,
        1,
      ]);
      expect(TransportRules.upNextIn(const [3, 1, 0, 2], 2, wrap: true), [
        3,
        1,
        0,
      ]);
      expect(TransportRules.upNextIn(const [5], 5, wrap: true), isEmpty);
    });

    test('a current item not in the order: nothing', () {
      expect(TransportRules.upNextIn(const [0, 1], 4), isEmpty);
      expect(TransportRules.upNextIn(const [], 0, wrap: true), isEmpty);
    });
  });
}
