import 'playback_engine.dart';

/// What skip next and skip previous move to (WI-024). Pure Dart.
///
/// Positions are in play order (the order the engine plays its sources,
/// shuffled or not), never in queue order, so a skip lands on the item that
/// would have played next on its own.
abstract final class TransportRules {
  /// Skip previous restarts the current item once more than this has played;
  /// up to it, skip previous goes to the item before (the same threshold as
  /// Android's media player default, `maxSeekToPreviousPositionMs` = 3000).
  static const previousRestartsAfter = Duration(seconds: 3);

  /// Whether skip previous at [position] restarts the current item.
  static bool previousRestarts(Duration position) =>
      position > previousRestartsAfter;

  /// The source index played after [current], or null at the end of
  /// [playOrder] (and when [current] is not in it). With [wrap] (repeat all)
  /// the first item follows the last.
  static int? nextIn(List<int> playOrder, int current, {bool wrap = false}) =>
      _step(playOrder, current, 1, wrap);

  /// The source index played before [current], or null at the start of
  /// [playOrder] (and when [current] is not in it). With [wrap] (repeat all)
  /// the last item comes before the first.
  static int? previousIn(
    List<int> playOrder,
    int current, {
    bool wrap = false,
  }) => _step(playOrder, current, -1, wrap);

  /// The source indices that play after [current], in play order: the rest
  /// of [playOrder], then, with [wrap] (repeat all), the items before
  /// [current] (what plays after the wrap). Empty when [current] is not in
  /// [playOrder]. (The "Up next" list, WI-025.)
  static List<int> upNextIn(
    List<int> playOrder,
    int current, {
    bool wrap = false,
  }) {
    final at = playOrder.indexOf(current);
    if (at < 0) return const [];
    return [...playOrder.skip(at + 1), if (wrap) ...playOrder.take(at)];
  }

  /// Whether a skip by the user wraps around the play order in [mode].
  ///
  /// Repeat one loops an item only while it plays on its own; skips move as
  /// with repeat off (as Android's media player navigates in repeat one).
  static bool skipsWrap(EngineRepeat mode) => mode == EngineRepeat.all;

  static int? _step(List<int> order, int current, int by, bool wrap) {
    final at = order.indexOf(current);
    if (at < 0) return null;
    var to = at + by;
    if (to < 0 || to >= order.length) {
      if (!wrap) return null;
      to %= order.length;
    }
    return order[to];
  }
}
