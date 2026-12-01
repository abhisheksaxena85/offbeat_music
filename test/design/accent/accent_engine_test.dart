import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/accent_engine.dart';
import 'package:offbeat_music/design/accent/accent_extractor.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';

import '../support.dart';
import 'images.dart';

/// One UI frame at 60 Hz.
const _frameBudget = Duration(microseconds: 16667);

/// Runs [work] while a 1 ms periodic timer ticks on this (the UI) isolate,
/// and returns the longest gap between two ticks. A gap shorter than one
/// frame means the work never held the UI isolate long enough to drop a
/// frame.
Future<({Duration maxGap, Duration total})> _measure(
  Future<void> Function() work,
) async {
  final clock = Stopwatch()..start();
  var last = clock.elapsed;
  var maxGap = Duration.zero;
  final ticker = Timer.periodic(const Duration(milliseconds: 1), (_) {
    final now = clock.elapsed;
    if (now - last > maxGap) maxGap = now - last;
    last = now;
  });
  try {
    await work();
  } finally {
    ticker.cancel();
  }
  final tail = clock.elapsed - last;
  return (maxGap: tail > maxGap ? tail : maxGap, total: clock.elapsed);
}

/// Rounds of the background-isolate timing test (BUG-005).
const _rounds = 5;

/// Largest share of the UI-isolate block (the same work run on the UI
/// isolate) the median gap may reach while quantising in the background
/// (BUG-005).
const _maxShareOfUiBlock = 0.25;

/// Longest median UI-isolate block (the same work run on the UI isolate) at
/// which the machine counts as running at normal speed, so the background
/// median is also checked against one frame: 1.5 × the 300 ms measured on
/// the development Mac with nothing else running (BUG-005).
const _normalSpeedUiBlock = Duration(milliseconds: 450);

/// Test-only switch for BUG-005's fault proof: with
/// `--dart-define=ACCENT_TIMING_ON_UI=true`, the background-isolate timing
/// test quantises on the UI isolate instead, and must fail.
const _quantiseOnUi = bool.fromEnvironment('ACCENT_TIMING_ON_UI');

Future<AccentPalette> _quantiseInBackground(Uint8List rgba) =>
    _quantiseOnUi ? paletteFromRgba(rgba) : computePaletteInIsolate(rgba);

Duration _median(List<Duration> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}

/// Counts calls and returns a fixed palette, for cache tests.
class _CountingCompute {
  int calls = 0;
  Object? failNext;
  final completers = <Completer<AccentPalette>>[];
  bool hold = false;

  Future<AccentPalette> call(Uint8List rgba) async {
    calls++;
    if (failNext != null) {
      final error = failNext!;
      failNext = null;
      throw error;
    }
    if (hold) {
      final c = Completer<AccentPalette>();
      completers.add(c);
      return c.future;
    }
    return _blue;
  }
}

final _blue = AccentPalette.fallback.copyWith(accentDark: fromHex('#AEB8FF'));

Future<Uint8List> _fakeDecode(Uint8List encoded) async => encoded;

final _art = Uint8List.fromList([1, 2, 3, 4]);

void main() {
  group('decodeArtwork', () {
    testWidgets('scales large artwork down to 112 px, keeping its shape', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final encoded = await png(
          300,
          200,
          twoColourPainter(fromHex('#E4572E'), fromHex('#F7EBD5')),
        );
        final rgba = await decodeArtwork(encoded);
        expect(rgba.length, 112 * 75 * 4);
      });
    });

    testWidgets('never scales small artwork up', (tester) async {
      await tester.runAsync(() async {
        final encoded = await png(
          40,
          40,
          twoColourPainter(fromHex('#E4572E'), fromHex('#F7EBD5')),
        );
        final rgba = await decodeArtwork(encoded);
        expect(rgba.length, 40 * 40 * 4);
        // Straight RGBA: the first pixel is the top colour, opaque.
        expect(rgba.sublist(0, 4), [0xE4, 0x57, 0x2E, 0xFF]);
      });
    });

    testWidgets('throws an Exception for bytes that are not an image', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await expectLater(
          decodeArtwork(Uint8List.fromList(List.filled(64, 7))),
          throwsA(isA<Exception>()),
        );
      });
    });
  });

  group('AccentEngine with the real decoder and isolate', () {
    testWidgets('takes the accent from PNG artwork', (tester) async {
      await tester.runAsync(() async {
        final encoded = await png(
          256,
          256,
          twoColourPainter(fromHex('#2B3FD6'), fromHex('#FFB8D1')),
        );
        final engine = AccentEngine();
        final p = await engine.paletteFor('nightbus', encoded);
        expect(p, isNot(AccentPalette.fallback));
        // Same result as the pure function on the decoded pixels.
        expect(p, await paletteFromRgba(await decodeArtwork(encoded)));
      });
    });

    testWidgets('grey PNG artwork gives Brass (AC2)', (tester) async {
      await tester.runAsync(() async {
        final encoded = await png(
          256,
          256,
          twoColourPainter(fromHex('#3C3C3C'), fromHex('#BDBDBD')),
        );
        final p = await AccentEngine().paletteFor('grey', encoded);
        expect(p, AccentPalette.fallback);
        expect(hex(p.accentDark), '#F2C14E');
        expect(hex(p.accentLight), '#7A5A00');
      });
    });

    testWidgets('missing, empty or broken artwork gives Brass', (tester) async {
      await tester.runAsync(() async {
        final engine = AccentEngine();
        expect(await engine.paletteFor('a', null), AccentPalette.fallback);
        expect(
          await engine.paletteFor('b', Uint8List(0)),
          AccentPalette.fallback,
        );
        expect(
          await engine.paletteFor('c', Uint8List.fromList([0, 1, 2, 3, 4])),
          AccentPalette.fallback,
        );
      });
    });

    testWidgets('computePaletteInIsolate matches the pure function', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final rgba = colourNoise(seed: 5);
        expect(
          await computePaletteInIsolate(rgba),
          await paletteFromRgba(rgba),
        );
      });
    });
  });

  group('cache per album', () {
    test('computes an album once', () async {
      final compute = _CountingCompute();
      final engine = AccentEngine(decode: _fakeDecode, compute: compute.call);
      final first = await engine.paletteFor('album-1', _art);
      final second = await engine.paletteFor('album-1', _art);
      expect(first, _blue);
      expect(second, same(first));
      expect(compute.calls, 1);
      expect(engine.isCached('album-1'), isTrue);
    });

    test('shares one computation between concurrent requests', () async {
      final compute = _CountingCompute()..hold = true;
      final engine = AccentEngine(decode: _fakeDecode, compute: compute.call);
      final a = engine.paletteFor('album-1', _art);
      final b = engine.paletteFor('album-1', _art);
      await pumpEventQueue();
      expect(compute.calls, 1);
      compute.completers.single.complete(_blue);
      expect(await a, _blue);
      expect(await b, _blue);
    });

    test('computes each album separately', () async {
      final compute = _CountingCompute();
      final engine = AccentEngine(decode: _fakeDecode, compute: compute.call);
      await engine.paletteFor('album-1', _art);
      await engine.paletteFor('album-2', _art);
      expect(compute.calls, 2);
    });

    test('drops the least recently used album beyond capacity', () async {
      final compute = _CountingCompute();
      final engine = AccentEngine(
        capacity: 2,
        decode: _fakeDecode,
        compute: compute.call,
      );
      await engine.paletteFor('a', _art);
      await engine.paletteFor('b', _art);
      await engine.paletteFor('a', _art); // a is now the most recent
      await engine.paletteFor('c', _art); // evicts b
      expect(engine.isCached('a'), isTrue);
      expect(engine.isCached('b'), isFalse);
      expect(engine.isCached('c'), isTrue);
      expect(compute.calls, 3);
    });

    test('does not keep a failed computation', () async {
      final compute = _CountingCompute()..failNext = StateError('boom');
      final engine = AccentEngine(decode: _fakeDecode, compute: compute.call);
      await expectLater(
        engine.paletteFor('album-1', _art),
        throwsA(isA<StateError>()),
      );
      expect(engine.isCached('album-1'), isFalse);
      expect(await engine.paletteFor('album-1', _art), _blue);
      expect(compute.calls, 2);
    });

    test('caches the fallback of undecodable artwork', () async {
      final compute = _CountingCompute();
      var decodes = 0;
      final engine = AccentEngine(
        decode: (_) async {
          decodes++;
          throw Exception('not an image');
        },
        compute: compute.call,
      );
      expect(await engine.paletteFor('x', _art), AccentPalette.fallback);
      expect(await engine.paletteFor('x', _art), AccentPalette.fallback);
      expect(decodes, 1);
      expect(compute.calls, 0);
    });

    test('clear empties the cache', () async {
      final compute = _CountingCompute();
      final engine = AccentEngine(decode: _fakeDecode, compute: compute.call);
      await engine.paletteFor('album-1', _art);
      engine.clear();
      expect(engine.isCached('album-1'), isFalse);
      await engine.paletteFor('album-1', _art);
      expect(compute.calls, 2);
    });
  });

  group('UI isolate stays free (AC4)', () {
    testWidgets('a 3000 × 3000 artwork never blocks the UI isolate for a '
        'frame', (tester) async {
      await tester.runAsync(() async {
        // Warm up once: in debug/test builds the first call JIT-compiles the
        // code on the UI isolate; release builds are compiled ahead of time.
        await AccentEngine().paletteFor(
          'warm-up',
          await png(
            64,
            64,
            twoColourPainter(fromHex('#1F5B3A'), fromHex('#F6E27F')),
          ),
        );

        final encoded = await png(3000, 3000, (canvas, size) {
          canvas.drawRect(
            ui.Offset.zero & size,
            ui.Paint()
              ..shader = ui.Gradient.linear(
                ui.Offset.zero,
                ui.Offset(size.width, size.height),
                [fromHex('#0F4C5C'), fromHex('#F2D0A4'), fromHex('#E4572E')],
                [0, 0.5, 1],
              ),
          );
        });

        late AccentPalette palette;
        final run = await _measure(() async {
          palette = await AccentEngine().paletteFor('big', encoded);
        });
        // Evidence for the WI's "After" section.
        // ignore: avoid_print
        print(
          'AC4: 3000x3000 PNG (${encoded.length} bytes) -> '
          '${hex(palette.accentDark)} in ${run.total.inMilliseconds} ms; '
          'longest UI-isolate gap ${run.maxGap.inMicroseconds / 1000} ms',
        );
        expect(palette, isNot(AccentPalette.fallback));
        expect(run.maxGap, lessThan(_frameBudget));
      });
    });

    // A fixed budget on one run fails at random on a busy machine (BUG-005),
    // so the same work is measured both ways over several interleaved rounds
    // and the medians are compared: load slows both alike, while one
    // scheduling hiccup moves a median little.
    testWidgets('quantising runs in a background isolate', (tester) async {
      await tester.runAsync(() async {
        // 256 × 256 random colours: far more work than one frame allows.
        final rgba = colourNoise(seed: 9, size: 256);
        // Warm up both paths: debug/test builds JIT-compile on first use.
        await paletteFromRgba(colourNoise(seed: 1));
        await _quantiseInBackground(colourNoise(seed: 1));

        final onUi = <Duration>[];
        final inBackground = <Duration>[];
        for (var round = 0; round < _rounds; round++) {
          onUi.add((await _measure(() => paletteFromRgba(rgba))).maxGap);
          inBackground.add(
            (await _measure(() => _quantiseInBackground(rgba))).maxGap,
          );
        }
        final uiMedian = _median(onUi);
        final backgroundMedian = _median(inBackground);
        final normalSpeed = uiMedian <= _normalSpeedUiBlock;
        String ms(Iterable<Duration> ds) => ds
            .map((d) => (d.inMicroseconds / 1000).toStringAsFixed(1))
            .join(' ');
        // ignore: avoid_print
        print(
          'AC4: 256x256 noise, longest UI-isolate gap per round (ms): '
          'on the UI isolate [${ms(onUi)}], median ${ms([uiMedian])}; '
          'in the background [${ms(inBackground)}], median '
          '${ms([backgroundMedian])}'
          '${normalSpeed ? '' : '; machine busy, frame-budget check skipped'}'
          '${_quantiseOnUi ? ' (ACCENT_TIMING_ON_UI: broken variant)' : ''}',
        );
        // The work is big enough to matter: on the UI isolate it drops frames.
        expect(uiMedian, greaterThan(_frameBudget));
        // Main proof: off the UI isolate, the UI isolate is not held for
        // the work's duration, only for a small part of it.
        expect(
          backgroundMedian,
          lessThan(uiMedian * _maxShareOfUiBlock),
          reason: 'quantising held the UI isolate',
        );
        // And, on a machine running at normal speed, for less than one
        // frame. A busy machine stretches every gap, the timer's own
        // included, so a fixed budget is only checked at normal speed.
        if (normalSpeed) expect(backgroundMedian, lessThan(_frameBudget));
      });
    });
  });
}
