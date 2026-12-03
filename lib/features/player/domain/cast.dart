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
}
