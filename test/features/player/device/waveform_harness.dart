// WI-036 AC2 device check: how long the Kotlin WaveformPlugin takes to make
// a 5-minute track's waveform, and that the UI thread stays free meanwhile.
// Not a unit test and not part of the app; `flutter test` does not run it.
//
//   python3 test/features/player/device/push_waveform_audio.py
//   flutter run --profile -d <device> \
//     -t test/features/player/device/waveform_harness.dart \
//     --dart-define=URIS=<content URIs, comma-separated> [--dart-define=RUNS=3]
//
// First 5 s idle (a baseline), then for each URI, RUNS times: asks for the
// app's 280 levels while a bar keeps moving on screen, and logs the
// plugin's decode time (Kotlin worker thread), the round trip seen from
// Dart, and the frames drawn meanwhile (count, slowest build on the UI
// thread and raster, frames whose build or raster took over 16.7 ms). Every line goes
// to the log with the prefix `HARNESS` (`adb logcat -s flutter | grep
// HARNESS`).
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:offbeat_music/features/player/data/channel_waveform_source.dart';
import 'package:offbeat_music/features/player/domain/waveform.dart';

void log(String line) {
  // ignore: avoid_print
  print('HARNESS $line');
}

const String _uris = String.fromEnvironment('URIS');
const int _runs = int.fromEnvironment('RUNS', defaultValue: 3);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Moving());
  unawaited(_measure());
}

/// A bar that moves every frame, so frames keep being drawn.
class _Moving extends StatefulWidget {
  const _Moving();

  @override
  State<_Moving> createState() => _MovingState();
}

class _MovingState extends State<_Moving> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFF131110),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Align(
          alignment: Alignment(_c.value * 2 - 1, 0),
          child: const SizedBox(
            width: 40,
            height: 40,
            child: ColoredBox(color: Color(0xFFF2C14E)),
          ),
        ),
      ),
    ),
  );
}

Future<void> _measure() async {
  final uris = [
    for (final u in _uris.split(','))
      if (u.trim().isNotEmpty) Uri.parse(u.trim()),
  ];
  if (uris.isEmpty) {
    log('no URIS given');
    return;
  }
  // Let the first frames settle, then take an idle baseline.
  await Future<void>.delayed(const Duration(seconds: 3));
  final idle = await _framesDuring(
    () => Future<void>.delayed(const Duration(seconds: 5)),
  );
  log('idle (5 s, no waveform) ${idle.summary}');
  final source = ChannelWaveformSource();
  for (final uri in uris) {
    for (var run = 1; run <= _runs; run++) {
      final watch = Stopwatch()..start();
      List<double>? levels;
      Object? error;
      final frames = await _framesDuring(() async {
        try {
          levels = await source.levels(uri, count: Waveforms.levelCount);
        } on Object catch (e) {
          error = e;
        }
        watch.stop();
      });
      if (error != null) {
        log('uri=$uri run=$run failed: $error');
        continue;
      }
      final loud = Waveforms.normalise(levels!);
      log(
        'uri=$uri run=$run decodeMs=${source.lastDecodeTime?.inMilliseconds} '
        'roundTripMs=${watch.elapsedMilliseconds} ${frames.summary} '
        'levels=${loud.length} '
        'shape=${[for (var i = 0; i < 280; i += 40) loud[i].toStringAsFixed(2)]}',
      );
    }
  }
  log('done');
}

/// The frames drawn while [work] runs (and 300 ms after, for the engine's
/// report).
Future<_Frames> _framesDuring(Future<void> Function() work) async {
  final timings = <FrameTiming>[];
  void collect(List<FrameTiming> t) => timings.addAll(t);
  SchedulerBinding.instance.addTimingsCallback(collect);
  await work();
  await Future<void>.delayed(const Duration(milliseconds: 300));
  SchedulerBinding.instance.removeTimingsCallback(collect);
  return _Frames(timings);
}

/// Frame counts and the slowest UI-thread (build) and raster times; a frame
/// whose build or raster takes over 16.7 ms is late.
final class _Frames {
  _Frames(this.timings);

  final List<FrameTiming> timings;

  String get summary {
    const budget = Duration(microseconds: 16700);
    final build = timings.map((t) => t.buildDuration.inMicroseconds);
    final raster = timings.map((t) => t.rasterDuration.inMicroseconds);
    final lateBuild = timings.where((t) => t.buildDuration > budget).length;
    final lateRaster = timings.where((t) => t.rasterDuration > budget).length;
    return 'frames=${timings.length} maxBuildMs=${_ms(build)} '
        'buildOver16_7ms=$lateBuild maxRasterMs=${_ms(raster)} '
        'rasterOver16_7ms=$lateRaster';
  }
}

String _ms(Iterable<int> micros) => micros.isEmpty
    ? '-'
    : (micros.reduce((a, b) => a > b ? a : b) / 1000).toStringAsFixed(1);
