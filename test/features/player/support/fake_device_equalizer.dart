import 'dart:async';

import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';

/// A [DeviceEqualizer] for tests (WI-041): records every call; [info]
/// completes when the test calls [ready] (the player loaded audio) or
/// fails with [fail] (later reads wait for a new answer).
final class FakeDeviceEqualizer implements DeviceEqualizer {
  var _info = Completer<DeviceEqualizerInfo>();

  /// How often [info] was read.
  int infoReads = 0;

  /// Every call, in order: `enabled(true)`, `gains([...])`.
  final calls = <String>[];

  bool enabled = false;
  List<double>? gains;

  /// Makes [setGains] / [setEnabled] throw (the device refuses).
  Object? refuseWith;

  void ready(DeviceEqualizerInfo info) => _info.complete(info);

  void fail(Object error) {
    _info.completeError(error);
    _info = Completer<DeviceEqualizerInfo>();
  }

  @override
  Future<DeviceEqualizerInfo> get info {
    infoReads++;
    return _info.future;
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    final error = refuseWith;
    if (error != null) throw error;
    calls.add('enabled($enabled)');
    this.enabled = enabled;
  }

  @override
  Future<void> setGains(List<double> gainsDb) async {
    final error = refuseWith;
    if (error != null) throw error;
    calls.add('gains(${gainsDb.map((g) => g.toStringAsFixed(2)).join(', ')})');
    gains = gainsDb;
  }
}
