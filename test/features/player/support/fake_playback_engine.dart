import 'dart:async';

import 'package:offbeat_music/features/player/domain/playback_engine.dart';

/// A [PlaybackEngine] in memory, behaving like `JustAudioEngine` where the
/// handler can tell: a seek keeps play / pause, loading stops paused, stop
/// keeps the current index, an item in [missing] fails as soon as the engine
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
  /// the queue was set (BUG-002).
  Set<int> stalls = {};

  /// Called inside [setSources] before the new sources are loaded (e.g. to
  /// send an error about the old ones while the new ones load).
  void Function()? onSetSources;

  /// The play order; null means the engine's own (queue order, or the
  /// shuffled order while shuffle is on).
  List<int>? order;

  /// Length reported for every loaded item.
  Duration itemLength = const Duration(minutes: 3);

  EngineRepeat repeat = EngineRepeat.off;
  double volume = 1;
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
  Future<void> seek(Duration position, {int? index}) async {
    calls.add('seek($position, index: $index)');
    this.position = position;
    _land(index ?? _snapshot.index);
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
  Future<void> stop() async {
    calls.add('stop');
    _emit(playing: false, processing: EngineProcessing.idle);
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    disposed = true;
    await _snapshots.close();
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
      duration: nextIndex == null ? null : itemLength,
    );
    _snapshots.add(_snapshot);
  }
}
