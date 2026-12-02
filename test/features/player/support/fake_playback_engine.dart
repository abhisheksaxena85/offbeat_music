import 'dart:async';

import 'package:offbeat_music/features/player/domain/playback_engine.dart';

/// A [PlaybackEngine] in memory, behaving like `JustAudioEngine` where the
/// handler can tell: a seek keeps play / pause (and never completes when it
/// lands on a [stalls] item), loading stops paused, stop keeps the current
/// index, an item in [missing] fails as soon as the engine
/// lands on it (an error event, processing idle, still "playing" as
/// just_audio leaves it). Every command is recorded in [calls].
///
/// The position does not move on its own: tests set [position] to say how
/// far the current item has played, or [push] the states a playing engine
/// sends.
final class FakePlaybackEngine implements PlaybackEngine {
  /// Each command as text, e.g. `seek(0:00:00.000000, index: 2)`.
  final calls = <String>[];

  /// The loaded sources.
  List<Uri> sources = const [];

  /// Indices of sources that cannot be played.
  Set<int> missing = {};

  /// Indices of sources the engine gets stuck on: landing there, it stays
  /// loading and reports nothing, as just_audio does on a file deleted after
  /// the queue was set (BUG-002). A [seek] that lands there does not
  /// complete on its own either (see [stuckSeeks]).
  Set<int> stalls = {};

  /// The answers of seeks that landed on a stalled item, oldest first: none
  /// is ever completed by the fake (just_audio drops them when the stuck
  /// player is stopped or given new sources); a test may complete one, e.g.
  /// with an error, to stand for a late answer.
  final stuckSeeks = <Completer<void>>[];

  /// Called inside [setSources] before the new sources are loaded (e.g. to
  /// send an error about the old ones while the new ones load).
  void Function()? onSetSources;

  /// When set, queue edits (insert, remove, move, play order) wait for it
  /// before they apply, as a real engine takes a moment (WI-025: edits
  /// asked for one after another must not interleave).
  Completer<void>? editGate;

  /// The play order; null means the engine's own (queue order, or the
  /// shuffled order while shuffle is on).
  List<int>? order;

  /// Length reported for every loaded item.
  Duration itemLength = const Duration(minutes: 3);

  /// The time the engine's own states are stamped with (WI-025: provider
  /// tests give it their fake clock).
  DateTime Function() now = DateTime.now;

  EngineRepeat repeat = EngineRepeat.off;
  double volume = 1;
  double speed = 1;
  bool shuffle = false;

  /// The order made when shuffle was turned on (or a queue loaded with it
  /// on): the current item, then the others from the last down, so tests
  /// can tell it from queue order.
  List<int> _shuffled = const [];

  @override
  Duration position = Duration.zero;

  bool disposed = false;

  final _snapshots = StreamController<EngineSnapshot>.broadcast(sync: true);
  EngineSnapshot _snapshot = EngineSnapshot();

  @override
  EngineSnapshot get snapshot => _snapshot;

  @override
  Stream<EngineSnapshot> get snapshots => _snapshots.stream;

  @override
  List<int> get playOrder =>
      order ??
      (shuffle ? _shuffled : [for (var i = 0; i < sources.length; i++) i]);

  @override
  Future<void> setSources(
    List<Uri> sources, {
    int index = 0,
    Duration position = Duration.zero,
    List<int>? playOrder,
  }) async {
    calls.add(
      'setSources(${sources.length}, index: $index'
      '${playOrder == null ? '' : ', order: $playOrder'})',
    );
    onSetSources?.call();
    this.sources = List.unmodifiable(sources);
    this.position = position;
    if (sources.isEmpty) {
      _emit(
        playing: false,
        processing: EngineProcessing.idle,
        clearIndex: true,
      );
      return;
    }
    _shuffled = playOrder != null && playOrder.length == sources.length
        ? List.unmodifiable(playOrder)
        : _shuffledFrom(index);
    _land(index, playing: false);
  }

  @override
  Future<void> insertSources(
    int index,
    List<Uri> sources, {
    List<int>? playOrder,
  }) async {
    calls.add(
      'insertSources($index, ${sources.length}'
      '${playOrder == null ? '' : ', order: $playOrder'})',
    );
    await editGate?.future;
    if (sources.isEmpty) return;
    RangeError.checkValueInInterval(index, 0, this.sources.length, 'index');
    final count = sources.length;
    this.sources = List.unmodifiable(
      [...this.sources]..insertAll(index, sources),
    );
    _renumber((i) => i >= index ? i + count : i);
    _shuffled = _orderOr(playOrder, [
      ..._shuffled,
      for (var i = 0; i < count; i++) index + i,
    ]);
  }

  @override
  Future<void> removeSources(int start, int end, {List<int>? playOrder}) async {
    calls.add(
      'removeSources($start, $end'
      '${playOrder == null ? '' : ', order: $playOrder'})',
    );
    await editGate?.future;
    if (end <= start) return;
    RangeError.checkValidRange(start, end, sources.length);
    final current = _snapshot.index;
    if (current != null && current >= start && current < end) {
      throw StateError('the fake does not remove the current item');
    }
    final count = end - start;
    sources = List.unmodifiable([...sources]..removeRange(start, end));
    _shuffled = [
      for (final i in _shuffled)
        if (i < start || i >= end) i,
    ];
    _renumber((i) => i >= end ? i - count : i);
    _shuffled = _orderOr(playOrder, _shuffled);
  }

  @override
  Future<void> moveSource(int from, int to, {List<int>? playOrder}) async {
    calls.add(
      'moveSource($from, $to'
      '${playOrder == null ? '' : ', order: $playOrder'})',
    );
    await editGate?.future;
    RangeError.checkValidIndex(from, sources, 'from');
    RangeError.checkValidIndex(to, sources, 'to');
    final moved = [...sources];
    moved.insert(to, moved.removeAt(from));
    sources = List.unmodifiable(moved);
    _renumber((i) {
      if (i == from) return to;
      if (from < to && i > from && i <= to) return i - 1;
      if (to < from && i >= to && i < from) return i + 1;
      return i;
    });
    _shuffled = _orderOr(playOrder, _shuffled);
  }

  @override
  Future<void> setPlayOrder(List<int> order) async {
    calls.add('setPlayOrder($order)');
    await editGate?.future;
    _shuffled = _orderOr(order, _shuffled);
  }

  /// Gives every index-based value (the shuffled order, [missing],
  /// [stalls], the current index) its new index after an edit.
  void _renumber(int Function(int) newIndex) {
    _shuffled = [for (final i in _shuffled) newIndex(i)];
    missing = {for (final i in missing) newIndex(i)};
    stalls = {for (final i in stalls) newIndex(i)};
    final current = _snapshot.index;
    if (current != null && newIndex(current) != current) {
      _emit(index: newIndex(current));
    }
  }

  /// [given] when it lists every source index once, else [fallback].
  List<int> _orderOr(List<int>? given, List<int> fallback) {
    final valid =
        given != null &&
        given.length == sources.length &&
        given.toSet().length == given.length &&
        given.every((i) => i >= 0 && i < sources.length);
    return List.unmodifiable(valid ? given : fallback);
  }

  @override
  Future<void> play() async {
    calls.add('play');
    _emit(playing: true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    _emit(playing: false);
  }

  @override
  Future<void> seek(Duration position, {int? index}) {
    calls.add('seek($position, index: $index)');
    this.position = position;
    final target = index ?? _snapshot.index;
    _land(target);
    if (target != null && stalls.contains(target)) {
      final answer = Completer<void>();
      stuckSeeks.add(answer);
      return answer.future;
    }
    return Future.value();
  }

  @override
  Future<void> setRepeat(EngineRepeat mode) async {
    calls.add('setRepeat(${mode.name})');
    repeat = mode;
  }

  @override
  Future<void> setShuffle(bool enabled) async {
    calls.add('setShuffle($enabled)');
    if (enabled) _shuffled = _shuffledFrom(_snapshot.index ?? 0);
    shuffle = enabled;
  }

  @override
  Future<void> setVolume(double volume) async {
    calls.add('setVolume($volume)');
    this.volume = volume;
  }

  @override
  Future<void> setSpeed(double speed) async {
    calls.add('setSpeed($speed)');
    this.speed = speed;
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    _emit(playing: false, processing: EngineProcessing.idle);
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    disposed = true;
    await _snapshots.close();
    await _autoAdvances.close();
  }

  final _autoAdvances = StreamController<int>.broadcast(sync: true);

  @override
  Stream<int> get autoAdvances => _autoAdvances.stream;

  /// The current item ended and the engine moved on to [index] by itself,
  /// still playing, at its start (WI-042): the state, then the notice, as
  /// just_audio sends them.
  void autoAdvance(int index) {
    position = Duration.zero;
    _emit(index: index, processing: EngineProcessing.ready);
    _autoAdvances.add(index);
  }

  /// Reports that the source at [index] cannot be played.
  void fail({int? index, int? code, String? message}) {
    _snapshots.addError(
      PlaybackEngineException(index: index, code: code, message: message),
    );
  }

  /// Sends [snapshot] as the engine's state, as the real engine does while
  /// it plays (buffering, positions, an index it moved to on its own).
  void push(EngineSnapshot snapshot) {
    _snapshot = snapshot;
    _snapshots.add(snapshot);
  }

  /// Whether anything still listens to [snapshots].
  bool get hasListener => _snapshots.hasListener;

  /// Arrives at [index]: ready, failed when it is [missing], or loading
  /// for good when it is in [stalls].
  void _land(int? index, {bool? playing}) {
    if (index != null && stalls.contains(index)) {
      _emit(
        playing: playing,
        index: index,
        processing: EngineProcessing.loading,
      );
    } else if (index != null && missing.contains(index)) {
      _emit(playing: playing, index: index, processing: EngineProcessing.idle);
      fail(index: index, code: 0, message: 'Source error');
    } else {
      _emit(playing: playing, index: index, processing: EngineProcessing.ready);
    }
  }

  List<int> _shuffledFrom(int start) => [
    if (start < sources.length) start,
    for (var i = sources.length - 1; i >= 0; i--)
      if (i != start) i,
  ];

  void _emit({
    bool? playing,
    EngineProcessing? processing,
    int? index,
    bool clearIndex = false,
  }) {
    final nextIndex = clearIndex ? null : index ?? _snapshot.index;
    _snapshot = EngineSnapshot(
      playing: playing ?? _snapshot.playing,
      processing: processing ?? _snapshot.processing,
      index: nextIndex,
      updatePosition: position,
      updateTime: now(),
      duration: nextIndex == null ? null : itemLength,
    );
    _snapshots.add(_snapshot);
  }
}
