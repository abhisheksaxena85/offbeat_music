import 'package:just_audio/just_audio.dart';

/// just_audio's shuffle order, except that a newly loaded queue is shuffled
/// with [start] first (WI-024), or loaded in a given [order] (BUG-002).
///
/// just_audio 0.10.6 reshuffles every playlist it loads
/// (`AudioPlayer._load` calls `shuffle(initialIndex:)` after
/// `setAudioSources` has filled the order), which threw the loaded order
/// away: a restored session or a stall rebuild came back in a random order
/// (BUG-003). So the first reshuffle after the load keeps the loaded order;
/// any change before it, or [loaded], ends that.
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

  /// True from loading a new playlist until just_audio's load reshuffle
  /// (kept as it is), the next change, or [loaded].
  bool _keepLoadedOrder = false;

  /// The engine calls this when `setAudioSources` has finished, so a later
  /// reshuffle (turning shuffle on) is always a fresh one, even if just_audio
  /// did not reshuffle on load.
  void loaded() => _keepLoadedOrder = false;

  @override
  void clear() {
    _keepLoadedOrder = false;
    super.clear();
  }

  @override
  void insert(int index, int count) {
    final isLoad = indices.isEmpty && index == 0;
    _keepLoadedOrder = false;
    _insert(index, count);
    if (isLoad) _keepLoadedOrder = true;
    _takeNext();
  }

  @override
  void removeRange(int start, int end) {
    _keepLoadedOrder = false;
    super.removeRange(start, end);
    _takeNext();
  }

  @override
  void shuffle({int? initialIndex}) {
    final given = next;
    if (given != null && _isPermutation(given, indices.length)) {
      next = null;
      _keepLoadedOrder = false;
      indices
        ..clear()
        ..addAll(given);
      return;
    }
    if (_keepLoadedOrder) {
      _keepLoadedOrder = false;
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
