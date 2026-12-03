// Casting to Google Cast devices (WI-062, ADR-013): the devices found on the
// Wi-Fi and the session with one of them. Pure Dart; the app's
// [CastService] wraps `flutter_chrome_cast`, tests use a fake.

/// A Cast receiver found on the Wi-Fi: a Chromecast, a Nest speaker, a TV
/// or speaker with Cast built in.
final class CastDevice {
  const CastDevice({required this.id, required this.name, this.model});

  /// The receiver's id, stable while it stays on the network.
  final String id;

  /// The name its owner gave it ("Living room TV").
  final String name;

  /// Its model ("Chromecast", "Nest Audio"), when it says.
  final String? model;

  @override
  bool operator ==(Object other) =>
      other is CastDevice &&
      other.id == id &&
      other.name == name &&
      other.model == model;

  @override
  int get hashCode => Object.hash(id, name, model);

  @override
  String toString() => 'CastDevice($id, $name, $model)';
}

/// Where a cast session is in its life.
enum CastConnection {
  /// Not casting.
  off,

  /// Asked to cast, waiting for the receiver.
  connecting,

  /// Casting: the receiver plays.
  connected,

  /// Asked to stop, waiting for the receiver.
  disconnecting,
}

/// The cast session now: off, or with [device] at [connection].
final class CastSessionState {
  const CastSessionState(this.connection, {this.device});

  /// Not casting.
  static const off = CastSessionState(CastConnection.off);

  final CastConnection connection;

  /// The receiver, null when [connection] is [CastConnection.off].
  final CastDevice? device;

  /// Whether music goes to (or is about to go to) a receiver.
  bool get isActive => connection != CastConnection.off;

  /// Whether the receiver plays now.
  bool get isConnected => connection == CastConnection.connected;

  @override
  bool operator ==(Object other) =>
      other is CastSessionState &&
      other.connection == connection &&
      other.device == device;

  @override
  int get hashCode => Object.hash(connection, device);

  @override
  String toString() => 'CastSessionState(${connection.name}, $device)';
}

/// Finds Cast receivers and runs the session with one of them. A port; the
/// app's is `ChromeCastService` (`flutter_chrome_cast` and the Google Cast
/// SDK), tests use a fake.
abstract interface class CastService {
  /// Sets Cast up, once; later calls answer the first call's result. False
  /// when this phone cannot cast (no Google Play services, or Cast failed to
  /// start): then [devices] finds nothing and [connect] answers false.
  Future<bool> start();

  /// The receivers on the Wi-Fi, sorted by name, now and whenever that
  /// changes. Looks for them only while the stream has a listener
  /// (battery); several listeners share one search.
  Stream<List<CastDevice>> devices();

  /// The session now.
  CastSessionState get session;

  /// Every change of [session].
  Stream<CastSessionState> get sessionChanges;

  /// Starts casting to [device] ([CastConnection.connecting], then
  /// [CastConnection.connected] when the receiver answers). True when the
  /// request was made or [device] is already the session's; false when
  /// Cast is not available, [device] is not among the found ones, or the
  /// request failed.
  Future<bool> connect(CastDevice device);

  /// Stops casting and the receiver's playback. Nothing when not casting.
  Future<void> disconnect();

  /// The receiver's own volume, 0–1, while connected; null otherwise
  /// (WI-063).
  double? get volume;

  /// Every change of [volume].
  Stream<double?> get volumeChanges;

  /// Sets the receiver's volume to [value] (0–1). Nothing when not
  /// connected.
  Future<void> setVolume(double value);
}

/// What went wrong while casting, for the Output sheet to say (WI-063).
sealed class CastProblem {
  const CastProblem();
}

/// The phone has no Wi-Fi address for the receiver to fetch music from.
final class CastNoWifi extends CastProblem {
  const CastNoWifi();

  @override
  bool operator ==(Object other) => other is CastNoWifi;

  @override
  int get hashCode => (CastNoWifi).hashCode;

  @override
  String toString() => 'CastNoWifi()';
}

/// Android's Nearby devices permission (local network access, Android 17)
/// was refused: nothing was sent to [device]; the phone plays on.
final class CastAccessRefused extends CastProblem {
  const CastAccessRefused(this.device);

  final CastDevice device;

  @override
  bool operator ==(Object other) =>
      other is CastAccessRefused && other.device == device;

  @override
  int get hashCode => Object.hash(CastAccessRefused, device);

  @override
  String toString() => 'CastAccessRefused($device)';
}

/// [device] did not take the session (it refused, or never answered).
final class CastConnectFailed extends CastProblem {
  const CastConnectFailed(this.device);

  final CastDevice device;

  @override
  bool operator ==(Object other) =>
      other is CastConnectFailed && other.device == device;

  @override
  int get hashCode => Object.hash(CastConnectFailed, device);

  @override
  String toString() => 'CastConnectFailed($device)';
}

/// The session with [device] ended without being asked to (the device was
/// switched off, the Wi-Fi dropped, another phone took it over): the phone
/// has the music back, paused.
final class CastConnectionLost extends CastProblem {
  const CastConnectionLost(this.device);

  final CastDevice device;

  @override
  bool operator ==(Object other) =>
      other is CastConnectionLost && other.device == device;

  @override
  int get hashCode => Object.hash(CastConnectionLost, device);

  @override
  String toString() => 'CastConnectionLost($device)';
}
