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
/// and goes (WI-062, ADR-013), and starts sessions for the Output sheet
/// (WI-063).
///
/// - [connect]: starts the phone's file server first, so Android asks for
///   Nearby devices (local network access, Android 17) and the Wi-Fi is
///   checked before anything is sent to the device (owner decision
///   2026-12-04); then asks the device for a session.
/// - Connected: [OffbeatAudioHandler.castTo] a [CastEngine] on the
///   session's player (starting the server if [connect] did not).
/// - Ended, or moving to another device: [OffbeatAudioHandler.endCast]
///   (the phone takes the queue back, paused), then stops the server, so
///   the server runs only while a session is active or being started.
/// - Problems go to [problems] as [CastProblem]s: no Wi-Fi, access
///   refused, the device did not connect, the connection was lost.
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
  final _problems = StreamController<CastProblem>.broadcast();

  /// The session state last followed.
  CastSessionState _last = CastSessionState.off;

  /// Whether the session being started reached the receiver.
  bool _reached = false;

  /// [connect] calls between their server start and their answer.
  int _starting = 0;

  /// Counts [connect] calls; a problem is told once per attempt.
  int _attempt = 0;
  ({int attempt, CastProblem problem})? _told;
  bool _serverUp = false;

  /// Whether playback is on the receiver now.
  bool get casting => _casting;
  bool _casting = false;

  /// What went wrong while casting.
  Stream<CastProblem> get problems => _problems.stream;

  /// Starts following the session (the one now included).
  void attach() {
    _sessions ??= _cast.sessionChanges.listen(_onSession);
    _onSession(_cast.session);
  }

  /// The work of the latest session change, for tests to wait on.
  @visibleForTesting
  Future<void> get settled => _tail;

  /// Starts casting to [device]: the file server first (Android asks for
  /// Nearby devices here when it is not granted), then the session. True
  /// when the session was asked for; false when it was not, with the
  /// reason on [problems] (the phone plays on).
  Future<bool> connect(CastDevice device) async {
    _attempt++;
    _starting++;
    try {
      try {
        await _server.start();
        _serverUp = true;
      } on CastServerUnavailable catch (error) {
        _report(problemOf(error, device));
        return false;
      }
      final ok = await _cast.connect(device);
      if (!ok) _report(CastConnectFailed(device));
      return ok;
    } finally {
      _starting--;
      if (!_cast.session.isActive && !_casting) await _stopServer();
    }
  }

  void _onSession(CastSessionState state) {
    _tail = _tail.then((_) => _follow(state)).catchError((Object error) {
      debugPrint('Cast hand-over failed: $error');
    });
  }

  Future<void> _follow(CastSessionState state) async {
    final previous = _last;
    _last = state;
    if (state.connection == CastConnection.connecting &&
        state.device?.id != previous.device?.id) {
      _reached = false;
    }
    if (state.isConnected) _reached = true;

    if (state.isConnected && !_casting) {
      try {
        await _server.start();
        _serverUp = true;
      } on CastServerUnavailable catch (error) {
        final device = state.device;
        _report(device == null ? const CastNoWifi() : problemOf(error, device));
        // Not a lost connection: this side ends it.
        _last = CastSessionState.off;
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
      await _stopServer();
    }

    final device = previous.device;
    if (device != null && previous.isConnected && !state.isConnected) {
      // Left the receiver without being asked to (asking goes through
      // `disconnecting`); moving to another device is not a loss.
      final asked = state.connection == CastConnection.disconnecting;
      final moved = state.isActive && state.device?.id != device.id;
      if (!asked && !moved) _report(CastConnectionLost(device));
    } else if (device != null &&
        previous.connection == CastConnection.connecting &&
        state.connection == CastConnection.off &&
        !_reached) {
      _report(CastConnectFailed(device));
    }
    if (!state.isActive && !_casting && _starting == 0) await _stopServer();
  }

  Future<void> _stopServer() async {
    if (!_serverUp) return;
    _serverUp = false;
    await _server.stop();
  }

  /// Tells [problem] unless this attempt told it already (a refused
  /// request is seen both in [connect]'s answer and in the session going
  /// back to off).
  void _report(CastProblem problem) {
    final told = _told;
    if (told != null && told.attempt == _attempt && told.problem == problem) {
      return;
    }
    _told = (attempt: _attempt, problem: problem);
    if (!_problems.isClosed) _problems.add(problem);
  }

  /// The [CastProblem] for the server's [error] while casting to [device].
  static CastProblem problemOf(
    CastServerUnavailable error,
    CastDevice device,
  ) => switch (error.reason) {
    'localNetworkDenied' => CastAccessRefused(device),
    'noWifi' => const CastNoWifi(),
    _ => CastConnectFailed(device),
  };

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
