import 'package:just_audio/just_audio.dart';

/// just_audio's shuffle order, except that a newly loaded queue is shuffled
/// with [start] first (WI-024), or loaded in a given [order] (BUG-002).
///
/// just_audio fills the order of a new playlist by inserting every index at
/// a random place, so with shuffle on, "play this album shuffled from song 4"
/// would start anywhere in the order and skip next would leave out some
/// songs. Later inserts (queue edits, WI-025) and reshuffles behave as in
/// [DefaultShuffleOrder], unless the engine sets [next] first (WI-025: an
/// edit or a move in Up Next that must land at a given place in the play
/// order).
final class StartFirstShuffleOrder extends DefaultShuffleOrder {
  StartFirstShuffleOrder(this.start, {this.order, super.random});

  /// The source index the queue starts at.
  final int start;

  /// The order to load with instead of a new shuffle, e.g. the order kept
  /// when the handler rebuilds a playlist without the files that are gone;
  /// used only when it lists every source index once.
  final List<int>? order;

  /// The order to take after the next change just_audio makes to this one
  /// (an insert, a removal, a move or a reshuffle), instead of just_audio's
  /// own; used once, and only when it lists every index once at that point
  /// (a move removes, then inserts: it applies after the insert).
  List<int>? next;

  @override
  void insert(int index, int count) {
    _insert(index, count);
    _takeNext();
  }

  @override
  void removeRange(int start, int end) {
    super.removeRange(start, end);
    _takeNext();
  }

  @override
  void shuffle({int? initialIndex}) {
    final given = next;
    if (given != null && _isPermutation(given, indices.length)) {
      next = null;
      indices
        ..clear()
        ..addAll(given);
      return;
    }
    super.shuffle(initialIndex: initialIndex);
  }

  void _takeNext() {
    final given = next;
    if (given == null || !_isPermutation(given, indices.length)) return;
    next = null;
    indices
      ..clear()
      ..addAll(given);
  }

  void _insert(int index, int count) {
    if (indices.isEmpty && index == 0) {
      final given = order;
      if (given != null && _isPermutation(given, count)) {
        indices.addAll(given);
        return;
      }
      indices.addAll(List.generate(count, (i) => i));
      shuffle(initialIndex: start >= 0 && start < count ? start : null);
      return;
    }
    super.insert(index, count);
  }

  static bool _isPermutation(List<int> order, int count) =>
      order.length == count &&
      order.every((i) => i >= 0 && i < count) &&
      order.toSet().length == count;
}
