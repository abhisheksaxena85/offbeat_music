import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/play_queue.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';

MediaItem item(int n) => MediaItem(id: 'ms:$n', title: 'Song $n');

void main() {
  final items = [for (var n = 1; n <= 4; n++) item(n)];

  test('up next: the items after the current one, in queue order', () {
    final queue = PlayQueue(items: items, currentIndex: 1);
    expect(queue.current, items[1]);
    expect(queue.playOrder, [0, 1, 2, 3]);
    expect(queue.upNext, [QueueEntry(2, items[2]), QueueEntry(3, items[3])]);
  });

  test('with shuffle, in the shuffled play order (queue indices kept)', () {
    final queue = PlayQueue(
      items: items,
      currentIndex: 2,
      playOrder: const [2, 0, 3, 1],
      shuffle: true,
    );
    expect(queue.upNext, [
      QueueEntry(0, items[0]),
      QueueEntry(3, items[3]),
      QueueEntry(1, items[1]),
    ]);
  });

  test('repeat all: what plays after the wrap follows; repeat one and off '
      'do not wrap', () {
    PlayQueue at(RepeatMode repeat) =>
        PlayQueue(items: items, currentIndex: 2, repeat: repeat);
    expect([for (final e in at(RepeatMode.all).upNext) e.index], [3, 0, 1]);
    expect([for (final e in at(RepeatMode.one).upNext) e.index], [3]);
    expect([for (final e in at(RepeatMode.off).upNext) e.index], [3]);
  });

  test('nothing current (or an index outside the queue): no up next', () {
    expect(PlayQueue(items: items).upNext, isEmpty);
    expect(PlayQueue(items: items).current, isNull);
    expect(PlayQueue(items: items, currentIndex: 9).upNext, isEmpty);
    expect(PlayQueue.empty.upNext, isEmpty);
  });

  test('an order that is not every index once is replaced by queue order', () {
    for (final order in [
      const [0, 1, 2], // the previous queue's, shorter
      const [0, 1, 2, 2],
      const [0, 1, 2, 7],
      const [-1, 0, 1, 2],
    ]) {
      expect(
        PlayQueue(items: items, currentIndex: 0, playOrder: order).playOrder,
        [0, 1, 2, 3],
        reason: '$order',
      );
    }
  });

  test('equal by value, so the provider notifies only on a change', () {
    PlayQueue make() => PlayQueue(
      items: [for (var n = 1; n <= 4; n++) item(n)],
      currentIndex: 1,
      playOrder: const [1, 0, 3, 2],
      shuffle: true,
      repeat: RepeatMode.all,
    );
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
    expect(
      make(),
      isNot(
        PlayQueue(items: items, currentIndex: 1, playOrder: const [1, 0, 3, 2]),
      ),
    );
    expect(() => make().items.add(item(9)), throwsUnsupportedError);
  });
}
