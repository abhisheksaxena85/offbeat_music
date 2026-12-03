import 'dart:async';

import 'package:offbeat_music/features/player/domain/cast.dart';

/// A [CastService] for tests (WI-062): receivers are set with [found], a
/// connect answers at once (or as [connectResult] says) and moves to
/// connected unless [holdConnecting] is set; [receiverConnected] and
/// [receiverEnded] stand in for the receiver's own events.
final class FakeCastService implements CastService {
  FakeCastService({this.available = true});

  /// What [start] answers.
  bool available;

  /// What [connect] answers for a found device.
  bool connectResult = true;

  /// Keeps a connect at [CastConnection.connecting] until
  /// [receiverConnected].
  bool holdConnecting = false;

  int startCalls = 0;
  final connects = <CastDevice>[];
  int disconnects = 0;

  /// How many [devices] streams are listened to now (the search runs while
  /// this is above 0).
  int searches = 0;

  List<CastDevice> _found = const [];
  final _foundChanges = StreamController<List<CastDevice>>.broadcast();
  final _changes = StreamController<CastSessionState>.broadcast();
  CastSessionState _session = CastSessionState.off;

  /// Sets the receivers on the "Wi-Fi".
  set found(List<CastDevice> devices) {
    _found = List.unmodifiable(devices);
    _foundChanges.add(_found);
  }

  @override
  Future<bool> start() async {
    startCalls++;
    return available;
  }

  @override
  Stream<List<CastDevice>> devices() {
    late final StreamController<List<CastDevice>> out;
    StreamSubscription<List<CastDevice>>? changes;
    out = StreamController<List<CastDevice>>(
      onListen: () {
        searches++;
        out.add(available ? _found : const []);
        changes = _foundChanges.stream.listen(
          (devices) => out.add(available ? devices : const []),
        );
      },
      onCancel: () async {
        searches--;
        await changes?.cancel();
      },
    );
    return out.stream;
  }

  @override
  CastSessionState get session => _session;

  @override
  Stream<CastSessionState> get sessionChanges => _changes.stream;

  void _set(CastSessionState next) {
    if (next == _session) return;
    _session = next;
    _changes.add(next);
  }

  @override
  Future<bool> connect(CastDevice device) async {
    connects.add(device);
    if (!available || !connectResult || !_found.contains(device)) {
      return false;
    }
    _set(CastSessionState(CastConnection.connecting, device: device));
    if (!holdConnecting) receiverConnected();
    return true;
  }

  /// The receiver accepted the session.
  void receiverConnected() {
    final device = _session.device;
    if (device == null) return;
    _set(CastSessionState(CastConnection.connected, device: device));
  }

  /// The receiver ended the session itself (switched off, another phone
  /// took it, Wi-Fi lost).
  void receiverEnded() => _set(CastSessionState.off);

  @override
  Future<void> disconnect() async {
    if (!_session.isActive) return;
    disconnects++;
    _set(CastSessionState.off);
  }

  Future<void> dispose() async {
    await _foundChanges.close();
    await _changes.close();
  }
}
