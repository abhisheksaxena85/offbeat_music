import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../domain/cast.dart';
import '../domain/cast_media_server.dart';
import '../domain/remote_player.dart';
import 'cast_engine.dart';
import 'media_items.dart';
import 'offbeat_audio_handler.dart';

/// Hands playback to the Cast receiver and back as the cast session comes
/// and goes (WI-062, ADR-013).
///
/// - Connected: starts the phone's file server, then
///   [OffbeatAudioHandler.castTo] a [CastEngine] on the session's player.
/// - Ended, or moving to another device: [OffbeatAudioHandler.endCast]
///   (the phone takes the queue back, paused), then stops the server, so
///   the server runs only while a session is active.
/// - No Wi-Fi address for the server: casting is stopped again and the
///   problem goes to [problems] (WI-063 shows it).
final class CastHandover {
  CastHandover({
    required this._cast,
    required this._server,
    required this._handler,
    required this._remotePlayer,
  });

  final CastService _cast;
  final CastMediaServer _server;
  final OffbeatAudioHandler _handler;
  final RemotePlayer Function() _remotePlayer;

  StreamSubscription<CastSessionState>? _sessions;
  Future<void> _tail = Future<void>.value();
  final _problems = StreamController<Object>.broadcast();

  /// Whether playback is on the receiver now.
  bool get casting => _casting;
  bool _casting = false;

  /// What went wrong while starting casting (e.g. [CastServerUnavailable]).
  Stream<Object> get problems => _problems.stream;

  /// Starts following the session (the one now included).
  void attach() {
    _sessions ??= _cast.sessionChanges.listen(_onSession);
    _onSession(_cast.session);
  }

  /// The work of the latest session change, for tests to wait on.
  @visibleForTesting
  Future<void> get settled => _tail;

  void _onSession(CastSessionState state) {
    _tail = _tail.then((_) => _follow(state)).catchError((Object error) {
      debugPrint('Cast hand-over failed: $error');
      if (!_problems.isClosed) _problems.add(error);
    });
  }

  Future<void> _follow(CastSessionState state) async {
    if (state.isConnected && !_casting) {
      try {
        await _server.start();
      } on CastServerUnavailable catch (error) {
        if (!_problems.isClosed) _problems.add(error);
        await _cast.disconnect();
        return;
      }
      final engine = CastEngine(
        _remotePlayer(),
        _server,
        infoOf: (source) => infoOf(_handler.queue.value, source),
      );
      _casting = true;
      await _handler.castTo(engine);
    } else if (!state.isConnected && _casting) {
      _casting = false;
      await _handler.endCast();
      await _server.stop();
    }
  }

  /// Stops following the session; the hand-over stays as it is.
  Future<void> dispose() async {
    await _sessions?.cancel();
    _sessions = null;
    await _problems.close();
  }

  /// What the receiver shows for [source]: the first queue item playing it.
  static ({
    String title,
    String? artist,
    String? album,
    Uri? art,
    Duration? length,
  })
  infoOf(List<MediaItem> queue, Uri source) {
    for (final item in queue) {
      final Uri itemSource;
      try {
        itemSource = OffbeatMediaItems.sourceOf(item);
      } on ArgumentError {
        continue;
      }
      if (itemSource == source) {
        return (
          title: item.title,
          artist: item.artist,
          album: item.album,
          art: item.artUri,
          length: item.duration,
        );
      }
    }
    return (title: '', artist: null, album: null, art: null, length: null);
  }
}
