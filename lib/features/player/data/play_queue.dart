import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../domain/repeat_mode.dart';
import '../domain/transport_rules.dart';

/// One item of the queue and where it is in it (the index the queue
/// commands take, e.g. skip to it).
final class QueueEntry {
  const QueueEntry(this.index, this.item);

  /// Position in [PlayQueue.items] (queue order, not play order).
  final int index;
  final MediaItem item;

  @override
  bool operator ==(Object other) =>
      other is QueueEntry && other.index == index && other.item == item;

  @override
  int get hashCode => Object.hash(index, item);

  @override
  String toString() => 'QueueEntry($index, ${item.id})';
}

/// The queue as the Up Next screens show it (the `playQueueProvider`,
/// WI-025): the items in queue order, the current one, the order they play
/// in and the modes that change it.
final class PlayQueue {
  PlayQueue({
    required List<MediaItem> items,
    this.currentIndex,
    List<int>? playOrder,
    this.shuffle = false,
    this.repeat = RepeatMode.off,
  }) : items = List.unmodifiable(items),
       playOrder = List.unmodifiable(
         _isOrderOf(playOrder, items.length)
             ? playOrder!
             : [for (var i = 0; i < items.length; i++) i],
       );

  /// Nothing queued.
  static final empty = PlayQueue(items: const []);

  final List<MediaItem> items;

  /// Index of the current item in [items], or null when nothing is loaded.
  final int? currentIndex;

  /// Indices of [items] in the order they play. A given order that is not
  /// every index once (e.g. read while the handler swaps queues) is replaced
  /// by queue order.
  final List<int> playOrder;
  final bool shuffle;
  final RepeatMode repeat;

  MediaItem? get current {
    final index = currentIndex;
    return index != null && index >= 0 && index < items.length
        ? items[index]
        : null;
  }

  /// What plays after the current item, in play order; with repeat all, the
  /// items before it follow (what plays after the wrap). Empty when nothing
  /// is current.
  List<QueueEntry> get upNext {
    final index = currentIndex;
    if (current == null || index == null) return const [];
    return [
      for (final i in TransportRules.upNextIn(
        playOrder,
        index,
        wrap: repeat == RepeatMode.all,
      ))
        QueueEntry(i, items[i]),
    ];
  }

  static bool _isOrderOf(List<int>? order, int length) {
    if (order == null || order.length != length) return false;
    final seen = List.filled(length, false);
    for (final i in order) {
      if (i < 0 || i >= length || seen[i]) return false;
      seen[i] = true;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is PlayQueue &&
      other.currentIndex == currentIndex &&
      other.shuffle == shuffle &&
      other.repeat == repeat &&
      listEquals(other.items, items) &&
      listEquals(other.playOrder, playOrder);

  @override
  int get hashCode => Object.hash(
    currentIndex,
    shuffle,
    repeat,
    Object.hashAll(items),
    Object.hashAll(playOrder),
  );

  @override
  String toString() =>
      'PlayQueue(${items.length} items, current: $currentIndex, '
      'order: $playOrder, shuffle: $shuffle, repeat: ${repeat.name})';
}
