import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/cast.dart';
import '../domain/cast_media_server.dart';
import '../domain/remote_player.dart';
import 'audio_providers.dart';
import 'cast_handover.dart';
import 'channel_cast_media_server.dart';
import 'chrome_cast_remote_player.dart';
import 'chrome_cast_service.dart';

part 'cast_providers.g.dart';

// Casting (WI-062, ADR-013). Android only, Studio only: nothing here runs
// until a screen (WI-063's Output sheet) or the hand-over watches it.

/// The app's [CastService]; tests override it with a fake.
@Riverpod(keepAlive: true)
CastService castService(Ref ref) {
  final service = ChromeCastService();
  ref.onDispose(service.dispose);
  return service;
}

/// The cast session now and on every change.
@Riverpod(keepAlive: true)
Stream<CastSessionState> castSession(Ref ref) async* {
  final service = ref.watch(castServiceProvider);
  yield service.session;
  yield* service.sessionChanges;
}

/// The device music goes to (or is about to go to), or null when it plays
/// on the phone: Now Playing's output chip, the Studio tab, the mini-player
/// and Car mode name it (WI-063).
@Riverpod(keepAlive: true)
CastDevice? castTarget(Ref ref) {
  final session = ref.watch(castSessionProvider).value;
  if (session == null) return null;
  return switch (session.connection) {
    CastConnection.connecting || CastConnection.connected => session.device,
    CastConnection.off || CastConnection.disconnecting => null,
  };
}

/// The receiver's volume (0–1) while connected; null otherwise (WI-063).
@riverpod
Stream<double?> castVolume(Ref ref) async* {
  final service = ref.watch(castServiceProvider);
  yield service.volume;
  yield* service.volumeChanges;
}

/// Whether this phone can cast (Google Play services and Cast started);
/// asks Cast to start (once).
@riverpod
Future<bool> castAvailable(Ref ref) => ref.watch(castServiceProvider).start();

/// The latest casting problem, kept for the Output sheet until [clear]ed
/// (a new connect) or [forget]-ten once the sheet that told it closes: a connection lost while the
/// sheet was closed is still told when it opens (WI-063).
@Riverpod(keepAlive: true)
class CastProblems extends _$CastProblems {
  @override
  CastProblem? build() {
    final subscription = ref
        .watch(castHandoverProvider)
        .problems
        .listen((problem) => state = problem);
    ref.onDispose(subscription.cancel);
    return null;
  }

  void clear() => state = null;

  /// Clears [problem] if it is still the latest (a newer one stays).
  void forget(CastProblem problem) {
    if (ref.mounted && identical(state, problem)) state = null;
  }
}

/// The Cast receivers on the Wi-Fi; the search runs only while this is
/// watched (the device picker is open). Watching it also starts the
/// hand-over ([castHandoverProvider]): a session can only be started with
/// a device found here.
@riverpod
Stream<List<CastDevice>> castDevices(Ref ref) {
  ref.watch(castHandoverProvider);
  return ref.watch(castServiceProvider).devices();
}

/// The phone's file server for the receiver (WI-062); tests override it.
@Riverpod(keepAlive: true)
CastMediaServer castMediaServer(Ref ref) => ChannelCastMediaServer();

/// Makes a player for the session's receiver; tests override it.
@Riverpod(keepAlive: true)
RemotePlayer Function() castRemotePlayer(Ref ref) => ChromeCastRemotePlayer.new;

/// Hands playback to the receiver and back as the session comes and goes.
@Riverpod(keepAlive: true)
CastHandover castHandover(Ref ref) {
  final handover = CastHandover(
    cast: ref.watch(castServiceProvider),
    server: ref.watch(castMediaServerProvider),
    handler: ref.watch(audioHandlerProvider),
    remotePlayer: ref.watch(castRemotePlayerProvider),
  )..attach();
  ref.onDispose(handover.dispose);
  return handover;
}
