import 'dart:async';

import 'package:offbeat_music/features/player/domain/remote_player.dart';

/// A Cast receiver's player for tests (WI-062): records what it was asked
/// ([calls], [loaded], [appended]) and lets the test send its statuses
/// ([emit], [playing], [paused], [advance], [finish], [fail]) and
/// positions ([at]). Events are delivered synchronously.
final class FakeRemotePlayer implements RemotePlayer {
  final calls = <String>[];

  /// The receiver's queue: what was loaded last, then appended.
  List<RemoteItem> queue = const [];
  List<RemoteItem> loaded = const [];
  final appended = <RemoteItem>[];
  Duration loadedAt = Duration.zero;
  bool loadedPlaying = false;
  bool loadedRepeatOne = false;
  double rate = 1;

  final _statuses = StreamController<RemoteStatus>.broadcast(sync: true);
  final _positions = StreamController<Duration>.broadcast(sync: true);
  RemoteStatus _status = RemoteStatus.idle;
  Duration _position = Duration.zero;

  /// The URL the receiver is on.
  Uri? get current => _status.currentUrl;

  @override
  RemoteStatus get status => _status;

  @override
  Stream<RemoteStatus> get statuses => _statuses.stream;

  @override
  Duration get position => _position;

  @override
  Stream<Duration> get positions => _positions.stream;

  void emit(RemoteStatus status) {
    _status = status;
    _statuses.add(status);
  }

  /// The receiver plays [url] (the current one when null).
  void playing([Uri? url]) =>
      emit(RemoteStatus(RemotePlayerState.playing, currentUrl: url ?? current));

  void paused([Uri? url]) =>
      emit(RemoteStatus(RemotePlayerState.paused, currentUrl: url ?? current));

  /// The receiver moved on to the next song in its queue.
  void advance() {
    final i = queue.indexWhere((item) => item.url == current);
    playing(queue[i + 1].url);
  }

  void finish() => emit(
    RemoteStatus(
      RemotePlayerState.idle,
      currentUrl: current,
      idleReason: RemoteIdleReason.finished,
    ),
  );

  void fail() => emit(
    RemoteStatus(
      RemotePlayerState.idle,
      currentUrl: current,
      idleReason: RemoteIdleReason.error,
    ),
  );

  void at(Duration position) {
    _position = position;
    _positions.add(position);
  }

  @override
  Future<void> load(
    List<RemoteItem> items, {
    Duration position = Duration.zero,
    bool play = false,
    bool repeatOne = false,
  }) async {
    calls.add('load');
    loaded = List.unmodifiable(items);
    queue = [...items];
    appended.clear();
    loadedAt = position;
    loadedPlaying = play;
    loadedRepeatOne = repeatOne;
    _position = position;
    _status = RemoteStatus(
      play ? RemotePlayerState.playing : RemotePlayerState.paused,
      currentUrl: items.first.url,
    );
  }

  @override
  Future<void> append(List<RemoteItem> items) async {
    calls.add('append');
    appended.addAll(items);
    queue = [...queue, ...items];
  }

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> seek(Duration position) async {
    calls.add('seek ${position.inSeconds}');
    _position = position;
  }

  @override
  Future<void> setRate(double rate) async {
    calls.add('rate $rate');
    this.rate = rate;
  }

  @override
  Future<void> stop() async => calls.add('stop');
}
