// WI-062 session 1: the cast service over flutter_chrome_cast, with the
// plugin's platform interfaces faked (no Cast SDK in tests).

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_chrome_cast/cast_context.dart';
import 'package:flutter_chrome_cast/discovery.dart';
import 'package:flutter_chrome_cast/entities.dart';
import 'package:flutter_chrome_cast/enums.dart';
import 'package:flutter_chrome_cast/models.dart';
import 'package:flutter_chrome_cast/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/chrome_cast_service.dart';
import 'package:offbeat_music/features/player/domain/cast.dart';

GoogleCastDevice _device(String id, String name, {String? model}) =>
    GoogleCastDevice(
      deviceID: id,
      friendlyName: name,
      modelName: model,
      statusText: null,
      deviceVersion: '1',
      isOnLocalNetwork: true,
      category: 'cast',
      uniqueID: id,
    );

GoogleCastSession _session(
  GoogleCastDevice? device,
  GoogleCastConnectState state,
) => GoogleCastSessionAndroid(
  device: device,
  sessionID: 's1',
  connectionState: state,
  currentDeviceMuted: false,
  currentDeviceVolume: 0.5,
  deviceStatusText: '',
);

final class _FakeContext extends GoogleCastContextPlatformInterface {
  final options = <GoogleCastOptions>[];
  Object? error;
  bool answer = true;

  @override
  Future<bool> setSharedInstanceWithOptions(GoogleCastOptions castOptions) {
    options.add(castOptions);
    final error = this.error;
    if (error != null) return Future.error(error);
    return Future.value(answer);
  }
}

final class _FakeDiscovery
    implements GoogleCastDiscoveryManagerPlatformInterface {
  final _changes = StreamController<List<GoogleCastDevice>>.broadcast();
  final starts = <bool>[];
  int stops = 0;

  @override
  List<GoogleCastDevice> devices = const [];

  void find(List<GoogleCastDevice> found) {
    devices = found;
    _changes.add(found);
  }

  @override
  Stream<List<GoogleCastDevice>> get devicesStream => _changes.stream;

  @override
  Future<void> startDiscovery({bool activeScan = false}) async =>
      starts.add(activeScan);

  @override
  Future<void> stopDiscovery() async => stops++;

  @override
  Future<bool> isDiscoveryActiveForDeviceCategory(String category) async =>
      starts.length > stops;
}

final class _FakeSessions extends GoogleCastSessionManagerPlatformInterface {
  _FakeSessions() : super(token: Object());

  final _changes = StreamController<GoogleCastSession?>.broadcast();
  final started = <GoogleCastDevice>[];
  int ends = 0;
  bool startAnswer = true;
  bool endAnswer = true;
  Object? startError;

  /// Completes a start request when set (to look at the state in flight).
  Completer<bool>? holdStart;

  @override
  GoogleCastSession? currentSession;

  void emit(GoogleCastSession? session) {
    currentSession = session;
    _changes.add(session);
  }

  @override
  Stream<GoogleCastSession?> get currentSessionStream => _changes.stream;

  @override
  GoogleCastConnectState get connectionState =>
      currentSession?.connectionState ?? GoogleCastConnectState.disconnected;

  @override
  bool get hasConnectedSession =>
      connectionState == GoogleCastConnectState.connected;

  @override
  Future<bool> startSessionWithDevice(GoogleCastDevice device) async {
    started.add(device);
    final error = startError;
    if (error != null) throw error;
    final hold = holdStart;
    if (hold != null) return hold.future;
    return startAnswer;
  }

  @override
  Future<bool> endSessionAndStopCasting() async {
    ends++;
    return endAnswer;
  }

  final volumes = <double>[];

  @override
  void setDeviceVolume(double value) => volumes.add(value);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  late _FakeContext context;
  late _FakeDiscovery discovery;
  late _FakeSessions sessions;
  late ChromeCastService service;
  late List<CastSessionState> changes;

  final tv = _device('tv', 'Living room TV', model: 'Chromecast');
  final speaker = _device('sp', 'kitchen', model: 'Nest Audio');
  const tvDevice = CastDevice(
    id: 'tv',
    name: 'Living room TV',
    model: 'Chromecast',
  );

  setUp(() {
    context = _FakeContext();
    discovery = _FakeDiscovery();
    sessions = _FakeSessions();
    service = ChromeCastService(
      context: context,
      discovery: discovery,
      sessions: sessions,
    );
    changes = [];
    service.sessionChanges.listen(changes.add);
  });

  tearDown(() => service.dispose());

  /// Lists the devices until [discovery] has [found] them, so [connect]
  /// knows them; returns the subscription.
  Future<StreamSubscription<List<CastDevice>>> listFound(
    List<GoogleCastDevice> found,
  ) async {
    discovery.devices = found;
    final sub = service.devices().listen((_) {});
    await pumpEventQueue();
    return sub;
  }

  group('start', () {
    test('sets Cast up once with the Default Media Receiver, stopping '
        'when the app is closed', () async {
      expect(await service.start(), isTrue);
      expect(await service.start(), isTrue);
      expect(context.options, hasLength(1));
      final options = context.options.single as GoogleCastOptionsAndroid;
      expect(options.appId, 'CC1AD845');
      expect(options.stopCastingOnAppTerminated, isTrue);
    });

    test('a phone that cannot cast answers false, finds nothing and '
        'never connects', () async {
      context.error = PlatformException(code: 'CAST_ERROR');
      expect(await service.start(), isFalse);
      expect(await service.devices().first, isEmpty);
      expect(discovery.starts, isEmpty);
      expect(await service.connect(tvDevice), isFalse);
      expect(sessions.started, isEmpty);
      expect(service.session, CastSessionState.off);
      expect(context.options, hasLength(1), reason: 'not retried');
    });

    test('a missing plugin (tests, other platforms) is not an error', () async {
      context.error = MissingPluginException();
      expect(await service.start(), isFalse);
    });

    test('nothing runs before it is asked: no setup, no search', () async {
      await pumpEventQueue();
      expect(context.options, isEmpty);
      expect(discovery.starts, isEmpty);
    });
  });

  group('devices', () {
    test('searches (active scan) while listened, sorted by name, and '
        'follows changes', () async {
      discovery.devices = [tv];
      final seen = <List<CastDevice>>[];
      final sub = service.devices().listen(seen.add);
      await pumpEventQueue();
      expect(discovery.starts, [true]);
      expect(seen.single.map((d) => d.name), ['Living room TV']);

      discovery.find([tv, speaker]);
      await pumpEventQueue();
      expect(seen.last.map((d) => d.name), ['kitchen', 'Living room TV']);
      expect(seen.last.first.model, 'Nest Audio');

      await sub.cancel();
      expect(discovery.stops, 1);
    });

    test('two listeners share one search; it stops after the last', () async {
      final a = service.devices().listen((_) {});
      final b = service.devices().listen((_) {});
      await pumpEventQueue();
      expect(discovery.starts, hasLength(1));
      await a.cancel();
      expect(discovery.stops, 0);
      await b.cancel();
      expect(discovery.stops, 1);
      final c = service.devices().listen((_) {});
      await pumpEventQueue();
      expect(discovery.starts, hasLength(2));
      await c.cancel();
    });

    test('a blank name falls back to the model; one entry per id', () {
      final devices = castDevicesOf([
        _device('a', '  ', model: 'Nest Mini'),
        tv,
        tv,
      ]);
      expect(devices.map((d) => d.name), ['Living room TV', 'Nest Mini']);
      expect(castDeviceOf(_device('b', 'Den', model: ' ')).model, isNull);
    });
  });

  group('session', () {
    test('follows the SDK: connecting, connected, ended', () async {
      await service.start();
      sessions.emit(_session(tv, GoogleCastConnectState.connecting));
      sessions.emit(_session(tv, GoogleCastConnectState.connected));
      sessions.emit(_session(tv, GoogleCastConnectState.connected));
      sessions.emit(null);
      await pumpEventQueue();
      expect(changes, [
        const CastSessionState(CastConnection.connecting, device: tvDevice),
        const CastSessionState(CastConnection.connected, device: tvDevice),
        CastSessionState.off,
      ]);
      expect(service.session, CastSessionState.off);
    });

    test('a disconnected session is off, without its device', () {
      expect(
        sessionStateOf(_session(tv, GoogleCastConnectState.disconnected)),
        CastSessionState.off,
      );
      expect(
        sessionStateOf(_session(tv, GoogleCastConnectState.disconnecting))
            .connection,
        CastConnection.disconnecting,
      );
    });

    test('connect shows connecting at once, starts the SDK session with '
        'its device, and is connected when the receiver answers', () async {
      final sub = await listFound([tv, speaker]);
      sessions.holdStart = Completer<bool>();
      final connecting = service.connect(tvDevice);
      await pumpEventQueue();
      expect(
        service.session,
        const CastSessionState(CastConnection.connecting, device: tvDevice),
      );
      // An older "no session" the SDK replays meanwhile does not hide it.
      sessions.emit(null);
      await pumpEventQueue();
      expect(service.session.connection, CastConnection.connecting);

      sessions.holdStart!.complete(true);
      expect(await connecting, isTrue);
      expect(sessions.started, [tv]);
      sessions.emit(_session(tv, GoogleCastConnectState.connected));
      await pumpEventQueue();
      expect(service.session.isConnected, isTrue);
      expect(service.session.device, tvDevice);
      await sub.cancel();
    });

    test('a session the SDK started while the request was in flight is '
        'taken at once', () async {
      final sub = await listFound([tv]);
      sessions.currentSession = _session(tv, GoogleCastConnectState.connected);
      expect(await service.connect(tvDevice), isTrue);
      expect(service.session.isConnected, isTrue);
      await sub.cancel();
    });

    test(
      'connecting to the device already in the session does nothing',
      () async {
        final sub = await listFound([tv]);
        await service.connect(tvDevice);
        sessions.emit(_session(tv, GoogleCastConnectState.connected));
        await pumpEventQueue();
        expect(await service.connect(tvDevice), isTrue);
        expect(sessions.started, hasLength(1));
        await sub.cancel();
      },
    );

    test('a device not found on the Wi-Fi is not connected', () async {
      expect(await service.connect(tvDevice), isFalse);
      expect(sessions.started, isEmpty);
      expect(changes, isEmpty);
    });

    test(
      'a refused or failed request answers false and goes back to off',
      () async {
        final sub = await listFound([tv]);
        sessions.startAnswer = false;
        expect(await service.connect(tvDevice), isFalse);
        expect(service.session, CastSessionState.off);

        sessions.startError = PlatformException(code: 'CAST_ERROR');
        expect(await service.connect(tvDevice), isFalse);
        expect(service.session, CastSessionState.off);
        await pumpEventQueue();
        expect(changes.map((c) => c.connection), [
          CastConnection.connecting,
          CastConnection.off,
          CastConnection.connecting,
          CastConnection.off,
        ]);
        await sub.cancel();
      },
    );

    test('the receiver failing after the request ends at off', () async {
      final sub = await listFound([tv]);
      expect(await service.connect(tvDevice), isTrue);
      sessions.emit(_session(tv, GoogleCastConnectState.disconnected));
      await pumpEventQueue();
      expect(service.session, CastSessionState.off);
      await sub.cancel();
    });

    test('disconnect shows disconnecting, stops casting, then off', () async {
      final sub = await listFound([tv]);
      await service.connect(tvDevice);
      sessions.emit(_session(tv, GoogleCastConnectState.connected));
      await pumpEventQueue();
      changes.clear();

      await service.disconnect();
      expect(sessions.ends, 1);
      expect(
        service.session,
        const CastSessionState(CastConnection.disconnecting, device: tvDevice),
      );
      sessions.emit(null);
      await pumpEventQueue();
      expect(changes.map((c) => c.connection), [
        CastConnection.disconnecting,
        CastConnection.off,
      ]);
      await sub.cancel();
    });

    test('a refused stop goes back to what the SDK says', () async {
      final sub = await listFound([tv]);
      await service.connect(tvDevice);
      sessions.emit(_session(tv, GoogleCastConnectState.connected));
      await pumpEventQueue();
      sessions.endAnswer = false;
      await service.disconnect();
      expect(service.session.isConnected, isTrue);
      await sub.cancel();
    });

    test('disconnect when not casting does nothing', () async {
      await service.disconnect();
      await service.start();
      await service.disconnect();
      expect(sessions.ends, 0);
      expect(changes, isEmpty);
    });
  });

  group('volume (WI-063)', () {
    test('the receiver\'s volume comes with the session while connected, '
        'and goes with it', () async {
      await service.start();
      final volumes = <double?>[];
      service.volumeChanges.listen(volumes.add);
      expect(service.volume, isNull);

      sessions.emit(_session(tv, GoogleCastConnectState.connecting));
      await pumpEventQueue();
      expect(service.volume, isNull, reason: 'not before connected');

      sessions.emit(_session(tv, GoogleCastConnectState.connected));
      await pumpEventQueue();
      expect(service.volume, 0.5);

      sessions.emit(null);
      await pumpEventQueue();
      expect(service.volume, isNull);
      expect(volumes, [0.5, null]);
    });

    test('setVolume sets the receiver\'s volume (clamped) and shows it at '
        'once', () async {
      await service.start();
      sessions.emit(_session(tv, GoogleCastConnectState.connected));
      await pumpEventQueue();
      await service.setVolume(0.8);
      await service.setVolume(1.4);
      expect(sessions.volumes, [0.8, 1.0]);
      expect(service.volume, 1.0);
    });

    test('setVolume does nothing while not connected', () async {
      await service.start();
      await service.setVolume(0.3);
      expect(sessions.volumes, isEmpty);
      expect(service.volume, isNull);
    });
  });
}
