import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chrome_cast/cast_context.dart';
import 'package:flutter_chrome_cast/discovery.dart';
import 'package:flutter_chrome_cast/entities.dart';
import 'package:flutter_chrome_cast/enums.dart';
import 'package:flutter_chrome_cast/models.dart';
import 'package:flutter_chrome_cast/session.dart';

import '../domain/cast.dart';

/// The Default Media Receiver's app id: Google's own receiver, which plays
/// common audio formats without a receiver app of ours (ADR-013).
const defaultMediaReceiverAppId = 'CC1AD845';

/// [CastService] through `flutter_chrome_cast` (the Google Cast SDK),
/// WI-062.
///
/// The receiver app, Cast's notification (off: audio_service's notification
/// shows the cast state) and session resuming (off) are set by the app's
/// Kotlin `CastOptionsProvider`, named in the manifest; the plugin's own
/// options set here only cover what it keeps itself: casting stops when the
/// app is closed, as the phone's file server stops with it.
///
/// Discovery runs only while [devices] is listened to, with an active scan
/// (the picker is open then). A connect in flight shows
/// [CastConnection.connecting] at once; the SDK's session events take over
/// once the request is made.
final class ChromeCastService implements CastService {
  ChromeCastService({
    GoogleCastContextPlatformInterface? context,
    GoogleCastDiscoveryManagerPlatformInterface? discovery,
    GoogleCastSessionManagerPlatformInterface? sessions,
  }) : _context = context ?? GoogleCastContext.instance,
       _discovery = discovery ?? GoogleCastDiscoveryManager.instance,
       _sessions = sessions ?? GoogleCastSessionManager.instance;

  final GoogleCastContextPlatformInterface _context;
  final GoogleCastDiscoveryManagerPlatformInterface _discovery;
  final GoogleCastSessionManagerPlatformInterface _sessions;

  Future<bool>? _started;
  StreamSubscription<GoogleCastSession?>? _sessionEvents;
  final _changes = StreamController<CastSessionState>.broadcast();
  CastSessionState _session = CastSessionState.off;
  final _volumeChanges = StreamController<double?>.broadcast();
  double? _volume;

  /// The SDK's devices by id, as last found, to start a session with.
  final _found = <String, GoogleCastDevice>{};
  int _searches = 0;
  bool _connecting = false;
  bool _disposed = false;

  @override
  Future<bool> start() => _started ??= _start();

  Future<bool> _start() async {
    try {
      final ok = await _context.setSharedInstanceWithOptions(
        GoogleCastOptionsAndroid(
          appId: defaultMediaReceiverAppId,
          stopCastingOnAppTerminated: true,
        ),
      );
      if (!ok || _disposed) return false;
    } on PlatformException catch (error) {
      debugPrint('Cast is not available: ${error.code} ${error.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
    _sessionEvents = _sessions.currentSessionStream.listen(_onSession);
    return true;
  }

  void _onSession(GoogleCastSession? event) {
    final next = sessionStateOf(event);
    // The SDK sends the receiver's volume with each session event (it
    // sends no event of its own when only the volume changes).
    _setVolume(next.isConnected ? event?.currentDeviceVolume : null);
    // A request in flight shows `connecting` until the SDK answers it; an
    // older "nothing" the SDK replays meanwhile must not hide it.
    if (_connecting && next.connection == CastConnection.off) return;
    _set(next);
  }

  void _set(CastSessionState next) {
    if (next == _session || _disposed) return;
    _session = next;
    _changes.add(next);
  }

  void _setVolume(double? value) {
    final next = value?.clamp(0.0, 1.0).toDouble();
    if (next == _volume || _disposed) return;
    _volume = next;
    _volumeChanges.add(next);
  }

  @override
  CastSessionState get session => _session;

  @override
  double? get volume => _volume;

  @override
  Stream<double?> get volumeChanges => _volumeChanges.stream;

  /// Sets the receiver's volume through the session (the SDK sends no
  /// answer, so [volume] shows the value asked for until the next session
  /// event).
  @override
  Future<void> setVolume(double value) async {
    if (!_session.isConnected || _volume == null) return;
    final next = value.clamp(0.0, 1.0).toDouble();
    try {
      _sessions.setDeviceVolume(next);
    } on PlatformException catch (error) {
      debugPrint('Cast volume failed: ${error.code} ${error.message}');
      return;
    }
    _setVolume(next);
  }

  @override
  Stream<CastSessionState> get sessionChanges => _changes.stream;

  @override
  Stream<List<CastDevice>> devices() {
    StreamSubscription<List<GoogleCastDevice>>? found;
    var searching = false;
    late final StreamController<List<CastDevice>> out;
    out = StreamController<List<CastDevice>>(
      onListen: () async {
        if (!await start() || out.isClosed) {
          if (!out.isClosed) out.add(const []);
          return;
        }
        searching = true;
        if (_searches++ == 0) {
          await _discovery.startDiscovery(activeScan: true);
        }
        if (out.isClosed) return;
        out.add(_remember(_discovery.devices));
        found = _discovery.devicesStream.listen(
          (devices) => out.add(_remember(devices)),
        );
      },
      onCancel: () async {
        await found?.cancel();
        if (searching && --_searches == 0) await _discovery.stopDiscovery();
        await out.close();
      },
    );
    return out.stream;
  }

  List<CastDevice> _remember(List<GoogleCastDevice> devices) {
    for (final device in devices) {
      _found[device.deviceID] = device;
    }
    return castDevicesOf(devices);
  }

  @override
  Future<bool> connect(CastDevice device) async {
    if (!await start()) return false;
    if (_session.isActive &&
        _session.connection != CastConnection.disconnecting &&
        _session.device?.id == device.id) {
      return true;
    }
    final target = _found[device.id];
    if (target == null) return false;
    final before = _session;
    _connecting = true;
    _set(CastSessionState(CastConnection.connecting, device: device));
    bool ok;
    try {
      ok = await _sessions.startSessionWithDevice(target);
    } on PlatformException catch (error) {
      debugPrint('Cast session failed: ${error.code} ${error.message}');
      ok = false;
    } finally {
      _connecting = false;
    }
    if (!ok) {
      _set(before.isActive ? before : CastSessionState.off);
      return false;
    }
    // The SDK may have answered while the request was in flight (only for
    // this device: when switching, it may still name the old one).
    final now = _sessions.currentSession;
    if (now != null && now.device?.deviceID == device.id) _onSession(now);
    return true;
  }

  @override
  Future<void> disconnect() async {
    if (!_session.isActive || _started == null || !await _started!) return;
    _set(
      CastSessionState(CastConnection.disconnecting, device: _session.device),
    );
    try {
      final ok = await _sessions.endSessionAndStopCasting();
      if (!ok) _onSession(_sessions.currentSession);
    } on PlatformException catch (error) {
      debugPrint('Cast stop failed: ${error.code} ${error.message}');
      _onSession(_sessions.currentSession);
    }
  }

  /// Stops listening to the SDK. The session itself is left as it is.
  Future<void> dispose() async {
    _disposed = true;
    await _sessionEvents?.cancel();
    await _changes.close();
    await _volumeChanges.close();
  }
}

/// [event] as a [CastSessionState]: off when there is no session or it is
/// disconnected.
@visibleForTesting
CastSessionState sessionStateOf(GoogleCastSession? event) {
  if (event == null) return CastSessionState.off;
  final connection = switch (event.connectionState) {
    GoogleCastConnectState.disconnected => CastConnection.off,
    GoogleCastConnectState.connecting => CastConnection.connecting,
    GoogleCastConnectState.connected => CastConnection.connected,
    GoogleCastConnectState.disconnecting => CastConnection.disconnecting,
  };
  if (connection == CastConnection.off) return CastSessionState.off;
  final device = event.device;
  return CastSessionState(
    connection,
    device: device == null ? null : castDeviceOf(device),
  );
}

/// [device] as a [CastDevice]; a blank name falls back to its model.
@visibleForTesting
CastDevice castDeviceOf(GoogleCastDevice device) {
  final model = device.modelName?.trim();
  final name = device.friendlyName.trim();
  return CastDevice(
    id: device.deviceID,
    name: name.isNotEmpty ? name : (model ?? ''),
    model: model == null || model.isEmpty ? null : model,
  );
}

/// [devices] as [CastDevice]s sorted by name (case ignored), one per id.
@visibleForTesting
List<CastDevice> castDevicesOf(List<GoogleCastDevice> devices) {
  final byId = <String, CastDevice>{
    for (final device in devices) device.deviceID: castDeviceOf(device),
  };
  return byId.values.toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}
