import 'dart:async';
import 'dart:math';

import '../domain/cast_media_server.dart';
import '../domain/playback_engine.dart';
import '../domain/remote_player.dart';
import '../domain/transport_rules.dart';

/// What the receiver shows for a queued source: title, artist, album,
/// picture (a local file) and length. The handler answers from its queue.
typedef CastItemInfo =
    ({String title, String? artist, String? album, Uri? art, Duration? length})
    Function(Uri source);

/// A queue item the receiver cannot play (WI-062: "skipped with a message,
/// never silently"): [skipped] is false when nothing castable is left.
typedef NotCastable = ({int index, bool skipped});

/// The [PlaybackEngine] while casting (WI-062, ADR-013): the queue plays on
/// a Cast receiver, fetched from the phone's [CastMediaServer].
///
/// The queue, play order, shuffle and repeat stay here, as on the phone; the
/// receiver holds a small window of it: the current song, and the next one
/// once [appendBefore] is left of the current (so it preloads and joins
/// without a gap, and an edit to Up Next before that needs nothing sent).
/// The Cast message limit (64 KB) rules out sending a long queue anyway.
///
/// - A song the receiver cannot play (its format, e.g. ALAC; or a file that
///   cannot be read) is passed over and reported on [notCastable] when
///   playback reaches it.
/// - Skips, jumps and edits that change the song after the current one
///   (after it was sent) load the receiver again at the current position:
///   a short break, as when the receiver changes songs.
/// - Repeat one is the receiver's own; repeat all wraps here.
/// - [setVolume] does nothing: the receiver's volume is the device's
///   (WI-063). [setSpeed] sets the receiver's rate.
final class CastEngine implements PlaybackEngine {
  CastEngine(
    this._remote,
    this._server, {
    required this._infoOf,
    this.appendBefore = const Duration(seconds: 15),
    DateTime Function()? now,
    Random? random,
  }) : _now = now ?? DateTime.now,
       _random = random ?? Random() {
    _statusSub = _remote.statuses.listen(_onStatus);
    _positionSub = _remote.positions.listen(_onPosition);
  }

  /// How long before the end of the current song the next one is sent.
  final Duration appendBefore;

  /// How many songs are looked at in one call to the server when finding
  /// the next castable one.
  static const lookAhead = 8;

  final RemotePlayer _remote;
  final CastMediaServer _server;
  final CastItemInfo _infoOf;
  final DateTime Function() _now;
  final Random _random;
  late final StreamSubscription<RemoteStatus> _statusSub;
  late final StreamSubscription<Duration> _positionSub;

  final _snapshots = StreamController<EngineSnapshot>.broadcast();
  final _autoAdvances = StreamController<int>.broadcast();
  final _notCastable = StreamController<NotCastable>.broadcast();

  List<Uri> _sources = const [];

  /// One key per queue entry (`e<n>`), stable through edits: what the
  /// receiver's URLs name.
  List<String> _keys = const [];
  int _nextKey = 0;
  List<int> _shuffled = const [];
  bool _shuffle = false;
  EngineRepeat _repeat = EngineRepeat.off;

  int? _index;
  bool _playing = false;
  EngineProcessing _processing = EngineProcessing.idle;
  Duration _position = Duration.zero;
  DateTime _positionTime = DateTime.now();
  Duration? _duration;

  /// The entry the receiver is on, and the URLs it was sent (url → key).
  String? _loadedKey;
  final _keyOfUrl = <Uri, String>{};

  /// The next song sent to the receiver: its entry, and the first entry in
  /// play order after the current when it was sent (a change to that means
  /// the receiver's next is wrong), and what was passed over to reach it.
  String? _appendedKey;
  String? _appendedAfter;
  List<int> _passedOver = const [];
  bool _appending = false;

  /// The receiver reached the end with nothing after (repeat off).
  bool _completed = false;

  /// The last load found nothing castable from the current song on; play
  /// does nothing until the queue, the place or the order changes.
  bool _nothingCastable = false;

  /// What each source was found to be: castable or not (from the server).
  final _castable = <Uri, bool>{};

  /// Entries already reported on [notCastable] (once each, as the
  /// handler's failures are; a new queue starts over).
  final _reported = <String>{};

  /// The last answer of the server, by entry key.
  Map<String, CastServedMedia> _served = const {};

  Future<void> _tail = Future<void>.value();
  bool _disposed = false;

  /// The songs the receiver cannot play, as playback reaches them.
  Stream<NotCastable> get notCastable => _notCastable.stream;

  @override
  EngineSnapshot get snapshot => EngineSnapshot(
    playing: _playing,
    processing: _processing,
    index: _index,
    updatePosition: _position,
    updateTime: _positionTime,
    duration: _duration,
  );

  @override
  Stream<EngineSnapshot> get snapshots => _snapshots.stream;

  @override
  Stream<int> get autoAdvances => _autoAdvances.stream;

  @override
  Duration get position {
    if (!_playing || _processing != EngineProcessing.ready) return _position;
    final moved = _position + _now().difference(_positionTime);
    final length = _duration;
    return length != null && moved > length ? length : moved;
  }

  @override
  List<int> get playOrder => _shuffle
      ? List.unmodifiable(_shuffled)
      : List.unmodifiable([for (var i = 0; i < _sources.length; i++) i]);

  void _emit() {
    if (_disposed) return;
    _snapshots.add(snapshot);
  }

  Future<T> _run<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  String _newKey() => 'e${_nextKey++}';

  // ---- Queue ----

  @override
  Future<void> setSources(
    List<Uri> sources, {
    int index = 0,
    Duration position = Duration.zero,
    List<int>? playOrder,
  }) => _run(() async {
    _sources = List.unmodifiable(sources);
    _keys = [for (final _ in sources) _newKey()];
    _reported.clear();
    _shuffled = _isOrderOf(playOrder, sources.length)
        ? List.of(playOrder!)
        : _shuffledFrom(index);
    _playing = false;
    _completed = false;
    if (sources.isEmpty) {
      _index = null;
      _clearReceiver();
      _processing = EngineProcessing.idle;
      _setPosition(Duration.zero);
      await _remote.stop();
      _emit();
      return;
    }
    await _load(index.clamp(0, sources.length - 1), position, play: false);
  });

  @override
  Future<void> insertSources(
    int index,
    List<Uri> sources, {
    List<int>? playOrder,
  }) => _run(() async {
    final count = sources.length;
    if (count == 0) return;
    _sources = List.unmodifiable([
      ..._sources.take(index),
      ...sources,
      ..._sources.skip(index),
    ]);
    _keys = [
      ..._keys.take(index),
      for (final _ in sources) _newKey(),
      ..._keys.skip(index),
    ];
    final shifted = [for (final i in _shuffled) i >= index ? i + count : i];
    _shuffled = _isOrderOf(playOrder, _sources.length)
        ? List.of(playOrder!)
        : [...shifted, for (var k = 0; k < count; k++) index + k];
    await _afterEdit();
  });

  @override
  Future<void> removeSources(int start, int end, {List<int>? playOrder}) =>
      _run(() async {
        final count = end - start;
        if (count <= 0) return;
        _sources = List.unmodifiable([
          ..._sources.take(start),
          ..._sources.skip(end),
        ]);
        _keys = [..._keys.take(start), ..._keys.skip(end)];
        final kept = [
          for (final i in _shuffled)
            if (i < start) i else if (i >= end) i - count,
        ];
        _shuffled = _isOrderOf(playOrder, _sources.length)
            ? List.of(playOrder!)
            : kept;
        await _afterEdit();
      });

  @override
  Future<void> moveSource(int from, int to, {List<int>? playOrder}) =>
      _run(() async {
        if (from == to) return;
        final sources = [..._sources];
        final keys = [..._keys];
        sources.insert(to, sources.removeAt(from));
        keys.insert(to, keys.removeAt(from));
        int moved(int i) {
          if (i == from) return to;
          if (from < to && i > from && i <= to) return i - 1;
          if (from > to && i >= to && i < from) return i + 1;
          return i;
        }

        _sources = List.unmodifiable(sources);
        _keys = keys;
        _shuffled = _isOrderOf(playOrder, _sources.length)
            ? List.of(playOrder!)
            : [for (final i in _shuffled) moved(i)];
        await _afterEdit();
      });

  @override
  Future<void> setPlayOrder(List<int> order) => _run(() async {
    if (!_isOrderOf(order, _sources.length)) return;
    _shuffled = List.of(order);
    await _afterEdit();
  });

  /// After an edit: the current entry keeps its place by key; the receiver
  /// is loaded again only when the song sent as next is no longer next.
  Future<void> _afterEdit() async {
    _nothingCastable = false;
    final key = _loadedKey;
    if (key != null) {
      final at = _keys.indexOf(key);
      if (at >= 0) _index = at;
    }
    if (_appendedKey != null && _rawNextKey() != _appendedAfter) {
      await _reloadHere();
    } else {
      _emit();
    }
  }

  // ---- Transport ----

  @override
  Future<void> play() => _run(() async {
    final index = _index;
    if (index == null || _nothingCastable) return;
    _playing = true;
    if (_loadedKey == null || _completed) {
      final from = _completed ? Duration.zero : _position;
      _completed = false;
      await _load(index, from, play: true);
      return;
    }
    _emit();
    await _remote.play();
  });

  @override
  Future<void> pause() => _run(() async {
    final at = position;
    _playing = false;
    _setPosition(at);
    _emit();
    if (_loadedKey != null) await _remote.pause();
  });

  @override
  Future<void> seek(Duration position, {int? index}) => _run(() async {
    final target = index ?? _index;
    if (target == null || target < 0 || target >= _sources.length) return;
    _completed = false;
    if (target == _index && _loadedKey != null) {
      _setPosition(position);
      _emit();
      await _remote.seek(position);
      return;
    }
    await _load(target, position, play: _playing);
  });

  @override
  Future<void> setRepeat(EngineRepeat mode) => _run(() async {
    if (mode == _repeat) return;
    final wasOne = _repeat == EngineRepeat.one;
    _repeat = mode;
    if (_loadedKey == null) return;
    // Repeat one is set when loading; the window's next depends on wrap.
    if (wasOne || mode == EngineRepeat.one || _appendedKey != null) {
      await _reloadHere();
    }
  });

  @override
  Future<void> setShuffle(bool enabled) => _run(() async {
    if (enabled == _shuffle) return;
    _shuffle = enabled;
    _nothingCastable = false;
    if (enabled) _shuffled = _shuffledFrom(_index ?? 0);
    if (_appendedKey != null && _rawNextKey() != _appendedAfter) {
      await _reloadHere();
    } else {
      _emit();
    }
  });

  /// The receiver's volume is the device's own (WI-063); ducking, the
  /// normalised gain and the sleep timer's fade do not reach it.
  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setSpeed(double speed) => _remote.setRate(speed);

  @override
  Future<void> stop() => _run(() async {
    final at = position;
    _playing = false;
    _setPosition(at);
    _clearReceiver();
    _processing = EngineProcessing.idle;
    _emit();
    await _remote.stop();
  });

  /// Stops listening; the receiver is left as it is (the hand-over decides).
  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _statusSub.cancel();
    await _positionSub.cancel();
    await _snapshots.close();
    await _autoAdvances.close();
    await _notCastable.close();
  }

  // ---- The receiver's window ----

  void _clearReceiver() {
    _loadedKey = null;
    _appendedKey = null;
    _appendedAfter = null;
    _passedOver = const [];
    _keyOfUrl.clear();
  }

  void _setPosition(Duration position) {
    _position = position < Duration.zero ? Duration.zero : position;
    _positionTime = _now();
  }

  Future<void> _reloadHere() async {
    final index = _index;
    if (index == null) return;
    await _load(index, position, play: _playing);
  }

  /// Loads the receiver at the first castable song from [index] (in play
  /// order, wrapping with repeat all), at [position] when that is [index].
  Future<void> _load(int index, Duration position, {required bool play}) async {
    final found = await _firstCastable(index, keep: const []);
    _nothingCastable = found == null;
    if (found == null) {
      // Nothing from here on can be cast.
      final passed = _candidatesFrom(index).toList();
      _index = index;
      _playing = false;
      _clearReceiver();
      _processing = EngineProcessing.idle;
      _setPosition(Duration.zero);
      _emit();
      await _remote.stop();
      for (var k = 0; k < passed.length; k++) {
        _report(passed[k], skipped: false);
      }
      return;
    }
    final (target, passed) = found;
    final start = target == index ? position : Duration.zero;
    _index = target;
    _playing = play;
    _clearReceiver();
    final item = _itemFor(target);
    _loadedKey = _keys[target];
    _keyOfUrl[item.url] = _keys[target];
    _duration = item.duration;
    _processing = EngineProcessing.loading;
    _setPosition(start);
    _emit();
    for (final i in passed) {
      _report(i, skipped: true);
    }
    await _remote.load(
      [item],
      position: start,
      play: play,
      repeatOne: _repeat == EngineRepeat.one,
    );
  }

  /// Sends the next castable song to the receiver, once.
  Future<void> _appendNext() => _run(() async {
    final current = _index;
    if (_appending ||
        current == null ||
        _loadedKey == null ||
        _appendedKey != null ||
        _repeat == EngineRepeat.one) {
      return;
    }
    _appending = true;
    try {
      final after = _rawNextKey();
      final next = _rawNext(current);
      if (next == null || next == current) return;
      final found = await _firstCastable(
        next,
        keep: [current],
        stopAt: current,
      );
      if (found == null || _index != current || _appendedKey != null) return;
      final (target, passed) = found;
      if (target == current) return;
      final item = _itemFor(target);
      _keyOfUrl[item.url] = _keys[target];
      _appendedKey = _keys[target];
      _appendedAfter = after;
      _passedOver = passed;
      await _remote.append([item]);
    } finally {
      _appending = false;
    }
  });

  /// The next index in play order after [index] (wrapping with repeat all).
  int? _rawNext(int index) => TransportRules.nextIn(
    playOrder,
    index,
    wrap: _repeat == EngineRepeat.all,
  );

  String? _rawNextKey() {
    final index = _index;
    if (index == null) return null;
    final next = _rawNext(index);
    return next == null ? null : _keys[next];
  }

  /// [start] and what follows it in play order, until the end (or, with
  /// repeat all, until back at [start]).
  Iterable<int> _candidatesFrom(int start) sync* {
    var at = start;
    final seen = <int>{};
    while (seen.add(at)) {
      yield at;
      final next = _rawNext(at);
      if (next == null) return;
      at = next;
    }
  }

  /// The first castable index from [start] on, and the ones passed over to
  /// reach it; null when there is none (before [stopAt], when given). Asks
  /// the server about [lookAhead] songs at a time, keeping [keep] served.
  Future<(int, List<int>)?> _firstCastable(
    int start, {
    required List<int> keep,
    int? stopAt,
  }) async {
    final passed = <int>[];
    final candidates = _candidatesFrom(start)
        .takeWhile((i) => i != stopAt)
        .toList();
    for (var from = 0; from < candidates.length; from += lookAhead) {
      final batch = candidates.skip(from).take(lookAhead).toList();
      await _serve([...keep, ...batch]);
      for (final i in batch) {
        if (_castable[_sources[i]] ?? false) return (i, passed);
        passed.add(i);
      }
    }
    return null;
  }

  /// Serves [indices] (the songs and their pictures), replacing what was
  /// served; remembers which songs are castable.
  Future<void> _serve(List<int> indices) async {
    final entries = <CastMediaEntry>[];
    for (final i in indices.toSet()) {
      final source = _sources[i];
      entries.add(CastMediaEntry(key: _keys[i], source: source));
      final art = _infoOf(source).art;
      if (art != null) {
        entries.add(
          CastMediaEntry(
            key: 'a${_keys[i]}',
            source: art,
            kind: CastMediaKind.image,
          ),
        );
      }
    }
    _served = await _server.serve(entries);
    for (final i in indices) {
      final served = _served[_keys[i]];
      _castable[_sources[i]] = served != null && served.castable;
    }
  }

  RemoteItem _itemFor(int index) {
    final source = _sources[index];
    final key = _keys[index];
    final info = _infoOf(source);
    final served = _served[key]!;
    final art = _served['a$key'];
    return RemoteItem(
      url: served.url!,
      contentType: served.contentType,
      title: info.title,
      artist: info.artist,
      album: info.album,
      artUrl: art != null && art.castable ? art.url : null,
      duration: info.length,
    );
  }

  void _report(int index, {required bool skipped}) {
    if (_disposed || !_reported.add(_keys[index])) return;
    _notCastable.add((index: index, skipped: skipped));
  }

  // ---- The receiver's events ----

  void _onPosition(Duration position) {
    if (_loadedKey == null) return;
    _setPosition(position);
    final length = _duration;
    if (_playing &&
        _appendedKey == null &&
        !_appending &&
        (length == null || length - position <= appendBefore)) {
      unawaited(_appendNext());
    }
  }

  void _onStatus(RemoteStatus status) {
    if (_loadedKey == null || _disposed) return;
    final key = status.currentUrl == null
        ? null
        : _keyOfUrl[status.currentUrl!];
    if (status.currentUrl != null && key == null) {
      return; // About a song from before the last load.
    }
    if (key != null && key == _appendedKey) {
      _advanceTo(key);
    } else if (key != null && key != _loadedKey) {
      return; // About a song from before the last load.
    }
    if (status.duration != null && status.duration! > Duration.zero) {
      _duration = status.duration;
    }
    switch (status.state) {
      case RemotePlayerState.playing:
        _playing = true;
        _processing = EngineProcessing.ready;
      case RemotePlayerState.paused:
        _playing = false;
        _processing = EngineProcessing.ready;
      case RemotePlayerState.buffering:
        _processing = EngineProcessing.buffering;
      case RemotePlayerState.loading:
        _processing = EngineProcessing.loading;
      case RemotePlayerState.idle:
        _onIdle(status.idleReason);
        return;
    }
    _emit();
  }

  /// The receiver moved on to the song sent as next.
  void _advanceTo(String key) {
    final index = _keys.indexOf(key);
    if (index < 0) return;
    final passed = _passedOver;
    _loadedKey = key;
    _appendedKey = null;
    _appendedAfter = null;
    _passedOver = const [];
    _index = index;
    _duration = _infoOf(_sources[index]).length;
    _setPosition(Duration.zero);
    for (final i in passed) {
      _report(i, skipped: true);
    }
    if (!_disposed) _autoAdvances.add(index);
  }

  void _onIdle(RemoteIdleReason reason) {
    switch (reason) {
      case RemoteIdleReason.finished:
        final index = _index;
        final next = index == null ? null : _rawNext(index);
        if (next != null && _appendedKey == null && _playing) {
          // The app did not send the next song in time: load it now.
          unawaited(
            _run(() async {
              await _load(next, Duration.zero, play: true);
              if (_index != null) _autoAdvances.add(_index!);
            }),
          );
          return;
        }
        if (next == null || index == next) {
          if (_repeat == EngineRepeat.all && index != null) {
            unawaited(_run(() => _load(index, Duration.zero, play: true)));
            return;
          }
          _completed = true;
          _playing = false;
          _processing = EngineProcessing.completed;
          _emit();
        }
      case RemoteIdleReason.error:
        _processing = EngineProcessing.idle;
        _emit();
        if (!_disposed) {
          _snapshots.addError(
            PlaybackEngineException(
              index: _index,
              message: 'The Cast device could not play this song',
            ),
          );
        }
      case RemoteIdleReason.none:
      case RemoteIdleReason.cancelled:
      case RemoteIdleReason.interrupted:
        _processing = EngineProcessing.idle;
        _playing = false;
        _emit();
    }
  }

  // ---- Play order ----

  List<int> _shuffledFrom(int start) {
    final n = _sources.length;
    if (n == 0) return const [];
    final first = start.clamp(0, n - 1);
    final rest = [
      for (var i = 0; i < n; i++)
        if (i != first) i,
    ]..shuffle(_random);
    return [first, ...rest];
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
}
