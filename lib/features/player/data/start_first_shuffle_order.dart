import 'package:just_audio/just_audio.dart';

/// just_audio's shuffle order, except that a newly loaded queue is shuffled
/// with [start] first (WI-024), or loaded in a given [order] (BUG-002).
///
/// just_audio fills the order of a new playlist by inserting every index at
/// a random place, so with shuffle on, "play this album shuffled from song 4"
/// would start anywhere in the order and skip next would leave out some
/// songs. Later inserts (queue edits, WI-025) and reshuffles behave as in
/// [DefaultShuffleOrder].
final class StartFirstShuffleOrder extends DefaultShuffleOrder {
  StartFirstShuffleOrder(this.start, {this.order, super.random});

  /// The source index the queue starts at.
  final int start;

  /// The order to load with instead of a new shuffle, e.g. the order kept
  /// when the handler rebuilds a playlist without the files that are gone;
  /// used only when it lists every source index once.
  final List<int>? order;

  @override
  void insert(int index, int count) {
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
