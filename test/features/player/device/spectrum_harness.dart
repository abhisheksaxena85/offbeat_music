// WI-059 AC2 device check: how long the Kotlin WaveformPlugin takes to make
// a 5-minute track's spectrum (decode the whole track, FFT, file), and that
// the UI thread stays free meanwhile. Not a unit test and not part of the
// app; `flutter test` does not run it.
//
//   python3 test/features/player/device/push_waveform_audio.py
//   flutter run --profile -d <device> \
//     -t test/features/player/device/spectrum_harness.dart \
//     --dart-define=URIS=<content URIs, comma-separated> [--dart-define=RUNS=3]
//
// First 5 s idle (a baseline), then for each URI, RUNS times: makes the
// spectrum into the app's cache folder while a bar keeps moving on screen,
// and logs the plugin's time (Kotlin worker thread), the round trip seen
// from Dart, the frames drawn meanwhile (as waveform_harness.dart) and the
// spectrum's frame count and loudest band; then how far each spectrum is
// from the second URI's (the files are the same tone). Then one cancel check: a
// spectrum asked for and cancelled after 200 ms answers `cancelled`. Every
// line goes to the log with the prefix `HARNESS` (`adb logcat -s flutter |
// grep HARNESS`).
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:offbeat_music/features/player/data/channel_spectrum_source.dart';
import 'package:offbeat_music/features/player/data/spectrum_cache.dart';
import 'package:offbeat_music/features/player/domain/spectrum.dart';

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
  log('idle (5 s, no spectrum) ${idle.summary}');
  final source = ChannelSpectrumSource();
  final cache = await SpectrumCache.inAppSupport();
  final modified = DateTime.utc(2026);
  for (final uri in uris) {
    for (var run = 1; run <= _runs; run++) {
      final id = 'harness-${uri.pathSegments.last}';
      final path = await cache.prepare(id, modified);
      final watch = Stopwatch()..start();
      int? frames;
      Object? error;
      final timings = await _framesDuring(() async {
        try {
          frames = await source.make(uri, path);
        } on Object catch (e) {
          error = e;
        }
        watch.stop();
      });
      if (error != null) {
        log('uri=$uri run=$run failed: $error');
        continue;
      }
      final spectrum = await cache.read(id, modified);
      final mid = List<double>.filled(Spectrum.bands, 0);
      spectrum?.sample(spectrum.duration ~/ 2, mid);
      var loudest = 0;
      for (var b = 1; b < Spectrum.bands; b++) {
        if (mid[b] > mid[loudest]) loudest = b;
      }
      log(
        'uri=$uri run=$run makeMs=${source.lastMakeTime?.inMilliseconds} '
        'roundTripMs=${watch.elapsedMilliseconds} ${timings.summary} '
        'frames=$frames read=${spectrum?.frameCount} '
        'midLoudestBand=$loudest',
      );
    }
  }
  // The files are made from the same tone: how far each spectrum is from
  // the second URI's (mean difference per band and frame, 0–255).
  if (uris.length > 1) {
    final reference = await cache.read(
      'harness-${uris[1].pathSegments.last}',
      modified,
    );
    for (final uri in uris) {
      final other = await cache.read(
        'harness-${uri.pathSegments.last}',
        modified,
      );
      if (reference == null || other == null) continue;
      final n = reference.values.length < other.values.length
          ? reference.values.length
          : other.values.length;
      var sum = 0;
      for (var i = 0; i < n; i++) {
        sum += (reference.values[i] - other.values[i]).abs();
      }
      log(
        'uri=$uri meanDiffFromSecond=${(sum / n).toStringAsFixed(2)} '
        'over $n values',
      );
    }
  }
  // Cancel check: the first URI again, cancelled after 200 ms.
  final path = await cache.prepare('harness-cancel', modified);
  final watch = Stopwatch()..start();
  final made = source.make(uris.first, path);
  await Future<void>.delayed(const Duration(milliseconds: 200));
  await source.cancel();
  try {
    await made;
    log('cancel: finished anyway after ${watch.elapsedMilliseconds} ms');
  } on SpectrumCancelled {
    log('cancel: cancelled, answered after ${watch.elapsedMilliseconds} ms');
  }
  await cache.clear();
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
