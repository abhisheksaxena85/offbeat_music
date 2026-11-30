import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/start_first_shuffle_order.dart';

/// Loads a playlist of [count] the way just_audio does (`clear`, then one
/// `insert(0, count)`).
List<int> loaded(int start, int count, {int seed = 1}) {
  final order = StartFirstShuffleOrder(start, random: Random(seed))
    ..clear()
    ..insert(0, count);
  return order.indices;
}

void main() {
  test('a new queue is shuffled with the start item first', () {
    for (var seed = 0; seed < 50; seed++) {
      for (final (start, count) in [(0, 2), (3, 10), (9, 10), (17, 40)]) {
        final indices = loaded(start, count, seed: seed);
        expect(indices.first, start, reason: 'seed $seed, start $start');
        expect(
          [...indices]..sort(),
          List.generate(count, (i) => i),
          reason: 'every item once',
        );
      }
    }
  });

  test('the rest is actually shuffled', () {
    final orders = {
      for (var seed = 0; seed < 20; seed++) loaded(0, 12, seed: seed).join(','),
    };
    expect(orders.length, greaterThan(1));
    expect(orders, isNot(contains(List.generate(12, (i) => i).join(','))));
  });

  test('empty, one item, and a start outside the queue', () {
    expect(loaded(0, 0), isEmpty);
    expect(loaded(0, 1), [0]);
    final outside = loaded(5, 4);
    expect([...outside]..sort(), [0, 1, 2, 3]);
  });

  test('later inserts and reshuffles work as in just_audio', () {
    final order = StartFirstShuffleOrder(2, random: Random(3))
      ..clear()
      ..insert(0, 5)
      ..insert(5, 2);
    expect([...order.indices]..sort(), List.generate(7, (i) => i));

    order.shuffle(initialIndex: 4);
    expect(order.indices.first, 4);
    expect([...order.indices]..sort(), List.generate(7, (i) => i));
  });

  test('a given order is loaded as it is (BUG-002 rebuild)', () {
    final order = StartFirstShuffleOrder(2, order: [0, 3, 2, 1])
      ..clear()
      ..insert(0, 4);
    expect(order.indices, [0, 3, 2, 1]);
  });

  test('a given order that is not every index once is ignored', () {
    for (final wrong in [
      [0, 1],
      [0, 1, 1, 2],
      [0, 1, 2, 4],
    ]) {
      final order = StartFirstShuffleOrder(3, order: wrong, random: Random(1))
        ..clear()
        ..insert(0, 4);
      expect(order.indices.first, 3, reason: '$wrong');
      expect([...order.indices]..sort(), [0, 1, 2, 3]);
    }
  });

  group('next: the order an edit lands on (WI-025)', () {
    StartFirstShuffleOrder fresh() =>
        StartFirstShuffleOrder(0, order: const [0, 1, 2, 3])
          ..clear()
          ..insert(0, 4);

    test('an insert takes the given order, once', () {
      final order = fresh()..next = const [0, 4, 5, 1, 2, 3];
      order.insert(1, 2);
      expect(order.indices, [0, 4, 5, 1, 2, 3]);
      expect(order.next, isNull);
    });

    test('a removal takes it', () {
      final order = fresh()..next = const [2, 0, 1];
      order.removeRange(3, 4);
      expect(order.indices, [2, 0, 1]);
    });

    test('a move (remove, then insert) takes it after the insert', () {
      final order = fresh()..next = const [0, 3, 1, 2];
      order
        ..removeRange(3, 4)
        ..insert(1, 1);
      expect(order.indices, [0, 3, 1, 2]);
      expect(order.next, isNull);
    });

    test('a reshuffle takes it (Up Next moves with shuffle on)', () {
      final order = fresh()..next = const [0, 2, 3, 1];
      order.shuffle(initialIndex: 0);
      expect(order.indices, [0, 2, 3, 1]);
      expect(order.next, isNull);
    });

    test('an order that does not fit is not taken', () {
      final order = fresh()..next = const [0, 1, 2, 9];
      order.removeRange(3, 4);
      expect([...order.indices]..sort(), [0, 1, 2]);
      expect(order.indices, isNot(const [0, 1, 2, 9]));
    });
  });

  group('the reshuffle just_audio makes when it loads (BUG-003)', () {
    /// What `AudioPlayer.setAudioSources` does in just_audio 0.10.6: the
    /// playlist's `_init` (`clear`, `insert(0, count)`), then `_load`, which
    /// always calls `shuffle(initialIndex: <initial index>)`.
    StartFirstShuffleOrder load(
      int start,
      int count, {
      List<int>? order,
      int seed = 1,
    }) => StartFirstShuffleOrder(start, order: order, random: Random(seed))
      ..clear()
      ..insert(0, count)
      ..shuffle(initialIndex: start);

    test('a given order is kept (restored session, stall rebuild)', () {
      for (var seed = 0; seed < 30; seed++) {
        expect(load(1, 3, order: const [1, 0, 2], seed: seed).indices, [
          1,
          0,
          2,
        ], reason: 'seed $seed');
        expect(
          load(4, 8, order: const [6, 4, 0, 7, 2, 5, 1, 3], seed: seed).indices,
          [6, 4, 0, 7, 2, 5, 1, 3],
          reason: 'the current item need not come first; seed $seed',
        );
      }
    });

    test('a new shuffled queue keeps the order it was loaded with', () {
      for (var seed = 0; seed < 30; seed++) {
        final first = StartFirstShuffleOrder(3, random: Random(seed))
          ..clear()
          ..insert(0, 10);
        final loadedOrder = List.of(first.indices);
        first.shuffle(initialIndex: 3);
        expect(first.indices, loadedOrder, reason: 'seed $seed');
        expect(first.indices.first, 3);
      }
    });

    test('only that one reshuffle: turning shuffle on later is fresh', () {
      final orders = <String>{};
      for (var seed = 0; seed < 20; seed++) {
        final order = load(
          0,
          8,
          order: const [0, 1, 2, 3, 4, 5, 6, 7],
          seed: seed,
        )..shuffle(initialIndex: 5);
        expect(order.indices.first, 5, reason: 'seed $seed');
        expect([...order.indices]..sort(), List.generate(8, (i) => i));
        orders.add(order.indices.join(','));
      }
      expect(orders.length, greaterThan(1));
    });

    test('an edit before the load reshuffle ends the wait', () {
      final order =
          StartFirstShuffleOrder(
              0,
              order: const [0, 1, 2, 3],
              random: Random(2),
            )
            ..clear()
            ..insert(0, 4)
            ..insert(4, 1)
            ..shuffle(initialIndex: 4);
      expect(order.indices.first, 4);
    });

    test('loaded() ends the wait when no load reshuffle came', () {
      final order =
          StartFirstShuffleOrder(
              0,
              order: const [0, 1, 2, 3],
              random: Random(2),
            )
            ..clear()
            ..insert(0, 4)
            ..loaded()
            ..shuffle(initialIndex: 2);
      expect(order.indices.first, 2);
    });

    test('an order for the next edit still wins over the loaded order', () {
      final order = StartFirstShuffleOrder(0, order: const [0, 1, 2, 3])
        ..clear()
        ..insert(0, 4)
        ..next = const [0, 2, 3, 1]
        ..shuffle(initialIndex: 0);
      expect(order.indices, [0, 2, 3, 1]);
      expect(order.next, isNull);
    });
  });
}
