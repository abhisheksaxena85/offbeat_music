// WI-060 AC3 device check: the real app (lib/main.dart, unchanged) with
// its frame timings logged, so the Visualizer's build and raster times can
// be read while it plays. Not a unit test and not part of the app;
// `flutter test` does not run it.
//
//   python3 test/features/player/device/push_visualizer_audio.py
//   flutter run --profile -d <device> \
//     -t test/features/player/device/visualizer_harness.dart
//
// Every 10 s it logs the frames drawn in that window with their build and
// raster times (average, 90th percentile, slowest, and how many took over
// 16.7 ms), prefixed `HARNESS` (`adb logcat -s flutter | grep HARNESS`).
// Reinstall the app afterwards (the harness replaces it; data is kept).
import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:offbeat_music/main.dart' as app;

void log(String line) {
  // ignore: avoid_print
  print('HARNESS $line');
}

final List<FrameTiming> _window = [];

void main() {
  app.main();
  SchedulerBinding.instance.addTimingsCallback(_window.addAll);
  Timer.periodic(const Duration(seconds: 10), (_) => _report());
}

void _report() {
  if (_window.isEmpty) {
    log('frames=0');
    return;
  }
  final build = [for (final t in _window) t.buildDuration.inMicroseconds]
    ..sort();
  final raster = [for (final t in _window) t.rasterDuration.inMicroseconds]
    ..sort();
  String stats(List<int> us) {
    final avg = us.reduce((a, b) => a + b) / us.length / 1000;
    final p90 = us[(us.length * 0.9).floor().clamp(0, us.length - 1)] / 1000;
    final max = us.last / 1000;
    final over = us.where((u) => u > 16667).length;
    return 'avg=${avg.toStringAsFixed(2)} p90=${p90.toStringAsFixed(2)} '
        'max=${max.toStringAsFixed(2)} over16.7=$over';
  }

  log(
    'frames=${_window.length} build[${stats(build)}] '
    'raster[${stats(raster)}]',
  );
  _window.clear();
}
