// WI-060 session 1: the Studio visualizer's bars and their sync — the
// motion (spectrum sampled per screen frame and eased, the waveform
// stand-in, the cross-fade, the resting line, reduce motion), the bars
// widget on a fake frame stream, and the feed that keeps WI-059's
// scheduler going while the visualizer watches it. Fictional data only.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/data/play_queue.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/data/spectrum_cache.dart';
import 'package:offbeat_music/features/player/data/spectrum_providers.dart';
import 'package:offbeat_music/features/player/data/spectrum_scheduler.dart';
import 'package:offbeat_music/features/player/domain/spectrum.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_bars.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/visualizer_motion.dart';

const int bands = Spectrum.bands;
const Duration frame = Duration(microseconds: 16667);

/// A spectrum of [frames] frames whose band b of frame k is `value(k, b)`.
Spectrum spectrumOf(int frames, int Function(int frame, int band) value) =>
    Spectrum(
      frames,
      Uint8List.fromList([
        for (var k = 0; k < frames; k++)
          for (var b = 0; b < bands; b++) value(k, b),
      ]),
    );

/// 4 s of music: the first second loud in band 3 only, the second in band
/// 18 only, the third in bands 8 and 9, the fourth silent.
final Spectrum segments = spectrumOf(80, (k, b) {
  final second = k ~/ Spectrum.framesPerSecond;
  return switch (second) {
    0 when b == 3 => 255,
    1 when b == 18 => 255,
    2 when b == 8 || b == 9 => 255,
    _ => 0,
  };
});

/// A fictional waveform: quiet first half (0.2), loud second half (1).
final List<double> waveform = [
  for (var i = 0; i < 280; i++) i < 140 ? 0.2 : 1.0,
];

int loudest(List<double> levels) {
  var best = 0;
  for (var b = 1; b < levels.length; b++) {
    if (levels[b] > levels[best]) best = b;
  }
  return best;
}

/// Plays [motion] from [from] for [length] at 60 frames a second.
Duration play(
  VisualizerMotion motion, {
  required Duration from,
  required Duration length,
  Spectrum? spectrum,
  List<double>? waveform,
  Duration? duration,
  bool playing = true,
  bool reduceMotion = false,
  void Function(Duration position)? onFrame,
}) {
  var position = from;
  final end = from + length;
  while (position < end) {
    position += frame;
    motion.advance(
      frame,
      VisualizerInput(
        position: position,
        playing: playing,
        spectrum: spectrum,
        waveform: waveform,
        duration: duration,
      ),
      reduceMotion: reduceMotion,
    );
    onFrame?.call(position);
  }
  return position;
}

void main() {
  group('VisualizerMotion', () {
    test('bars follow the spectrum, in time with the position', () {
      final motion = VisualizerMotion();
      var at = play(
        motion,
        from: Duration.zero,
        length: const Duration(milliseconds: 700),
        spectrum: segments,
      );
      expect(motion.spectrumMix, 1);
      expect(loudest(motion.levels), 3);
      expect(motion.levels[3], greaterThan(0.95));
      expect(motion.levels[18], lessThan(0.01));

      at = play(
        motion,
        from: at,
        length: const Duration(milliseconds: 800),
        spectrum: segments,
      );
      // 1.5 s: the second second's band; band 3 has fallen (140 ms
      // release).
      expect(loudest(motion.levels), 18);
      expect(motion.levels[3], lessThan(0.05));

      play(
        motion,
        from: at,
        length: const Duration(milliseconds: 1000),
        spectrum: segments,
      );
      // 2.5 s: bands 8 and 9 together.
      expect(motion.levels[8], greaterThan(0.95));
      expect(motion.levels[9], greaterThan(0.95));
      expect(motion.levels[18], lessThan(0.05));
    });

    test('a beat shows within a frame or two: fast rise, slower fall', () {
      final motion = VisualizerMotion();
      final beat = spectrumOf(40, (k, b) => k == 20 && b == 5 ? 255 : 0);
      var peak = Duration.zero;
      var best = 0.0;
      final start = play(
        motion,
        from: Duration.zero,
        length: const Duration(milliseconds: 900),
        spectrum: beat,
      );
      play(
        motion,
        from: start,
        length: const Duration(milliseconds: 400),
        spectrum: beat,
        onFrame: (position) {
          if (motion.levels[5] > best) {
            best = motion.levels[5];
            peak = position;
          }
        },
      );
      // Frame 20's middle is 1.025 s; the bar peaks less than 2 screen
      // frames after it.
      expect(best, greaterThan(0.4));
      expect(
        (peak - const Duration(milliseconds: 1025)).inMicroseconds.abs(),
        lessThan(2 * frame.inMicroseconds),
      );
    });

    test('quiet bands sink: levels are raised to the contrast power', () {
      final motion = VisualizerMotion();
      final half = spectrumOf(20, (k, b) => 128);
      play(
        motion,
        from: Duration.zero,
        length: const Duration(seconds: 1),
        spectrum: half,
      );
      // (128 / 255) ^ 1.5 = 0.3556, below the raw 0.502.
      expect(motion.levels[0], closeTo(0.3556, 0.005));
    });

    test('before frames are ready: the waveform at low height', () {
      final motion = VisualizerMotion();
      const duration = Duration(minutes: 3);
      play(
        motion,
        from: const Duration(seconds: 20),
        length: const Duration(seconds: 1),
        waveform: waveform,
        duration: duration,
      );
      final quiet = List.of(motion.levels);
      play(
        motion,
        from: const Duration(seconds: 120),
        length: const Duration(seconds: 1),
        waveform: waveform,
        duration: duration,
      );
      final loud = List.of(motion.levels);
      for (final level in [...quiet, ...loud]) {
        expect(level, lessThanOrEqualTo(VisualizerMotion.fallbackHeight));
      }
      // An arch: the middle bars stand taller than the edges.
      expect(loud[11], greaterThan(loud[0] * 3));
      expect(loud[12], greaterThan(loud[23] * 3));
      // It follows the loudness.
      expect(loud[11], greaterThan(quiet[11] * 3));
      expect(motion.spectrumMix, 0);
    });

    test('no waveform either: a low still arch while playing', () {
      final motion = VisualizerMotion();
      play(motion, from: Duration.zero, length: const Duration(seconds: 1));
      expect(motion.levels[11], greaterThan(0.1));
      expect(
        motion.levels[11],
        lessThan(
          VisualizerMotion.fallbackHeight * VisualizerMotion.fallbackFlat +
              0.01,
        ),
      );
    });

    test('the spectrum cross-fades in over 600 ms when it arrives', () {
      final motion = VisualizerMotion();
      final loud = spectrumOf(200, (k, b) => 255);
      const duration = Duration(seconds: 10);
      var at = play(
        motion,
        from: Duration.zero,
        length: const Duration(seconds: 1),
        waveform: waveform,
        duration: duration,
      );
      final before = motion.levels[0];
      at = play(
        motion,
        from: at,
        length: const Duration(milliseconds: 300),
        spectrum: loud,
        waveform: waveform,
        duration: duration,
      );
      expect(motion.spectrumMix, closeTo(0.5, 0.03));
      expect(motion.levels[0], greaterThan(before));
      expect(motion.levels[0], lessThan(0.7));
      play(
        motion,
        from: at,
        length: const Duration(milliseconds: 500),
        spectrum: loud,
        waveform: waveform,
        duration: duration,
      );
      expect(motion.spectrumMix, 1);
      expect(motion.levels[0], greaterThan(0.95));
    });

    test('a track change without a spectrum goes back to the waveform', () {
      final motion = VisualizerMotion();
      final at = play(
        motion,
        from: Duration.zero,
        length: const Duration(seconds: 1),
        spectrum: spectrumOf(40, (k, b) => 255),
      );
      expect(motion.spectrumMix, 1);
      play(
        motion,
        from: at,
        length: const Duration(seconds: 1),
        waveform: waveform,
        duration: const Duration(seconds: 10),
      );
      expect(motion.spectrumMix, 0);
      expect(
        motion.levels.reduce((a, b) => a > b ? a : b),
        lessThanOrEqualTo(VisualizerMotion.fallbackHeight),
      );
    });

    test('paused: the bars settle to the resting line', () {
      final motion = VisualizerMotion();
      final loud = spectrumOf(40, (k, b) => 255);
      final at = play(
        motion,
        from: Duration.zero,
        length: const Duration(seconds: 1),
        spectrum: loud,
      );
      expect(motion.settled, isFalse);
      play(
        motion,
        from: at,
        length: const Duration(milliseconds: 300),
        spectrum: loud,
        playing: false,
      );
      // Still sinking, smoothly.
      expect(motion.levels[0], inExclusiveRange(0.05, 0.6));
      expect(motion.settled, isFalse);
      play(
        motion,
        from: at,
        length: const Duration(seconds: 2),
        spectrum: loud,
        playing: false,
      );
      expect(
        motion.levels.every((l) => l < VisualizerMotion.restEpsilon),
        isTrue,
      );
      expect(motion.settled, isTrue);
    });

    test('reduce motion: at most 4 changes a second, each faded in', () {
      final motion = VisualizerMotion();
      final changes = <Duration>[];
      var last = List.of(motion.levels);
      final fades = <double>[];
      play(
        motion,
        from: Duration.zero,
        length: const Duration(seconds: 3),
        spectrum: segments,
        reduceMotion: true,
        onFrame: (position) {
          fades.add(motion.fade);
          final now = motion.levels;
          var changed = false;
          for (var b = 0; b < bands; b++) {
            if (now[b] != last[b]) changed = true;
          }
          if (changed) changes.add(position);
          last = List.of(now);
        },
      );
      expect(changes.length, inInclusiveRange(4, 12));
      for (var i = 1; i < changes.length; i++) {
        expect(
          changes[i] - changes[i - 1],
          greaterThanOrEqualTo(VisualizerMotion.reducedStep),
        );
      }
      // Each change fades in from 0 to 1 over 200 ms.
      expect(fades, contains(0.0));
      expect(fades.where((f) => f > 0 && f < 1), isNotEmpty);
      // The bars still show the music: band 18 in the second second.
      expect(loudest(motion.levels), isNot(3));
    });

    test('reduce motion, paused: one faded step down to the line', () {
      final motion = VisualizerMotion();
      final loud = spectrumOf(40, (k, b) => 255);
      final at = play(
        motion,
        from: Duration.zero,
        length: const Duration(seconds: 1),
        spectrum: loud,
        reduceMotion: true,
      );
      expect(motion.levels[0], greaterThan(0.9));
      play(
        motion,
        from: at,
        length: const Duration(milliseconds: 600),
        spectrum: loud,
        playing: false,
        reduceMotion: true,
      );
      expect(motion.levels.every((l) => l == 0), isTrue);
      expect(motion.settled, isTrue);
    });

    test('waveformAt: between the two nearest levels', () {
      final levels = [0.0, 1.0];
      const length = Duration(seconds: 2);
      expect(VisualizerMotion.waveformAt(levels, Duration.zero, length), 0);
      expect(
        VisualizerMotion.waveformAt(levels, const Duration(seconds: 1), length),
        closeTo(0.5, 1e-9),
      );
      expect(VisualizerMotion.waveformAt(levels, length, length), 1);
      expect(
        VisualizerMotion.waveformAt(null, Duration.zero, length),
        VisualizerMotion.fallbackFlat,
      );
      expect(
        VisualizerMotion.waveformAt(levels, Duration.zero, null),
        VisualizerMotion.fallbackFlat,
      );
    });
  });

  group('VisualizerBars', () {
    late DateTime clock;
    final start = DateTime.utc(2026, 12, 3, 9);

    setUp(() => clock = start);

    VisualizerFeed feed({
      Spectrum? spectrum,
      List<double>? waveform,
      bool playing = true,
      Duration from = Duration.zero,
    }) => VisualizerFeed(
      updatePosition: from,
      updateTime: start,
      playing: playing,
      advancing: playing,
      duration: const Duration(seconds: 4),
      spectrum: spectrum,
      waveform: waveform,
    );

    Widget host(
      ValueListenable<VisualizerFeed> feeds, {
      bool reduceMotion = false,
      bool visible = true,
    }) => MaterialApp(
      theme: OffbeatTheme.dark,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: reduceMotion,
        ),
        child: TickerMode(
          enabled: visible,
          child: ValueListenableBuilder(
            valueListenable: feeds,
            builder: (context, value, _) =>
                VisualizerBars(feed: value, now: () => clock),
          ),
        ),
      ),
    );

    VisualizerBarsState bars(WidgetTester tester) =>
        tester.state<VisualizerBarsState>(find.byType(VisualizerBars));

    /// Pumps [length] of screen frames, moving the playback clock along.
    Future<void> run(WidgetTester tester, Duration length) async {
      var elapsed = Duration.zero;
      while (elapsed < length) {
        elapsed += frame;
        clock = clock.add(frame);
        await tester.pump(frame);
      }
    }

    testWidgets('bars follow a fake frame stream', (tester) async {
      final feeds = ValueNotifier(feed());
      addTearDown(feeds.dispose);
      await tester.pumpWidget(host(feeds));
      expect(bars(tester).sampling, isTrue);
      // Frames arrive (the spectrum is made) while playing.
      await run(tester, const Duration(milliseconds: 100));
      feeds.value = feed(spectrum: segments);
      await run(tester, const Duration(milliseconds: 600));
      expect(loudest(bars(tester).motion.levels), 3);
      await run(tester, const Duration(milliseconds: 600));
      expect(loudest(bars(tester).motion.levels), 18);
      // A seek: the player's event moves the anchor; the bars follow.
      feeds.value = feed(
        spectrum: segments,
        from: const Duration(milliseconds: 2000),
      ).withTime(clock);
      await run(tester, const Duration(milliseconds: 300));
      expect(bars(tester).motion.levels[8], greaterThan(0.9));
      expect(bars(tester).motion.levels[18], lessThan(0.2));
    });

    testWidgets('fallback to the waveform before frames are ready', (
      tester,
    ) async {
      final feeds = ValueNotifier(feed(waveform: waveform));
      addTearDown(feeds.dispose);
      await tester.pumpWidget(host(feeds));
      await run(tester, const Duration(seconds: 1));
      final levels = bars(tester).motion.levels;
      expect(levels[11], greaterThan(0.01));
      expect(levels.every((l) => l <= VisualizerMotion.fallbackHeight), isTrue);
      expect(bars(tester).motion.spectrumMix, 0);
      feeds.value = feed(waveform: waveform, spectrum: segments);
      await run(tester, const Duration(milliseconds: 300));
      expect(bars(tester).motion.spectrumMix, inExclusiveRange(0.3, 0.7));
      await run(tester, const Duration(milliseconds: 400));
      expect(bars(tester).motion.spectrumMix, 1);
    });

    testWidgets('paused: the bars rest on a low line and sampling stops', (
      tester,
    ) async {
      final feeds = ValueNotifier(feed(spectrum: segments));
      addTearDown(feeds.dispose);
      await tester.pumpWidget(host(feeds));
      await run(tester, const Duration(milliseconds: 500));
      feeds.value = feed(spectrum: segments, playing: false);
      await run(tester, const Duration(seconds: 2));
      expect(bars(tester).motion.settled, isTrue);
      expect(bars(tester).sampling, isFalse);
      // Each bar a dot 8 × 8 on the middle line, at 45 % of the accent.
      final size = tester.getSize(find.byType(VisualizerBars));
      final middle = size.height / 2;
      final left = (size.width - VisualizerBars.width) / 2;
      final accent = OffbeatTheme.dark.colorScheme.primary;
      expect(
        find.byType(VisualizerBars),
        paints..rrect(
          rrect: RRect.fromLTRBR(
            left,
            middle - 4,
            left + 8,
            middle + 4,
            const Radius.circular(4),
          ),
          color: accent.withValues(alpha: accent.a * 0.45),
        ),
      );
      // Playing again starts sampling.
      feeds.value = feed(spectrum: segments);
      await tester.pump();
      expect(bars(tester).sampling, isTrue);
    });

    testWidgets('reduce motion: at most 4 updates a second, with fades', (
      tester,
    ) async {
      final feeds = ValueNotifier(feed(spectrum: segments));
      addTearDown(feeds.dispose);
      await tester.pumpWidget(host(feeds, reduceMotion: true));
      final changes = <DateTime>[];
      var last = List.of(bars(tester).motion.levels);
      var faded = false;
      for (var i = 0; i < 120; i++) {
        await run(tester, frame);
        final motion = bars(tester).motion;
        if (motion.fade > 0 && motion.fade < 1) faded = true;
        if (!listEquals(motion.levels, last)) changes.add(clock);
        last = List.of(motion.levels);
      }
      expect(changes.length, lessThanOrEqualTo(9));
      for (var i = 1; i < changes.length; i++) {
        expect(
          changes[i].difference(changes[i - 1]),
          greaterThanOrEqualTo(VisualizerMotion.reducedStep),
        );
      }
      expect(faded, isTrue);
    });

    testWidgets('hidden: nothing is sampled', (tester) async {
      final feeds = ValueNotifier(feed(spectrum: segments));
      addTearDown(feeds.dispose);
      await tester.pumpWidget(host(feeds, visible: false));
      await run(tester, const Duration(milliseconds: 500));
      expect(bars(tester).sampling, isFalse);
      expect(bars(tester).motion.levels.every((l) => l == 0), isTrue);
    });

    testWidgets('hidden from screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      final feeds = ValueNotifier(feed());
      addTearDown(feeds.dispose);
      await tester.pumpWidget(host(feeds));
      expect(
        find.descendant(
          of: find.byType(VisualizerBars),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('visualizerFeed', () {
    late Directory temp;
    late _FakeSpectrumSource source;
    late ProviderContainer container;
    final modified = DateTime.utc(2026, 11, 2);
    Uri uriOf(int n) => Uri.parse('content://media/external/audio/media/$n');
    MediaItem item(int n) => MediaItem(
      id: MediaId.mediaStore(n).value,
      title: 'Song $n',
      duration: const Duration(minutes: 3),
    );

    setUp(() {
      temp = Directory.systemTemp.createTempSync('offbeat_visualizer');
      source = _FakeSpectrumSource();
      container = ProviderContainer(
        overrides: [
          spectrumSourceProvider.overrideWithValue(source),
          spectrumCacheProvider.overrideWith(
            (ref) async => SpectrumCache(Directory('${temp.path}/spectra')),
          ),
          spectrumSchedulerProvider.overrideWith((ref) {
            final scheduler = SpectrumScheduler(
              source: source,
              cache: ref.watch(spectrumCacheProvider.future),
              track: (id) async =>
                  (uri: uriOf(int.parse(id.sourceId)), modified: modified),
            );
            ref.onDispose(scheduler.dispose);
            return scheduler;
          }),
          currentTrackProvider.overrideWith(() => _FakeCurrentTrack(item(1))),
          upNextProvider.overrideWithValue([QueueEntry(1, item(2))]),
          handlerPlaybackStateProvider.overrideWith(_FakePlaybackState.new),
          nowPlayingPlayingProvider.overrideWithValue(true),
          nowPlayingWaveformProvider.overrideWithValue(waveform),
        ],
      );
    });
    tearDown(() {
      container.dispose();
      temp.deleteSync(recursive: true);
    });

    test('nothing is made until the visualizer watches', () async {
      await _settle();
      expect(source.asked, isEmpty);
      expect(container.read(visualizerFeedProvider).waveform, waveform);
    });

    test('opening it makes the playing song\'s spectrum, then the next; '
        'the waveform stands in meanwhile', () async {
      final watching = container.listen(visualizerFeedProvider, (_, _) {});
      final first = watching.read();
      expect(first.spectrum, isNull);
      expect(first.waveform, waveform);
      expect(first.playing, isTrue);
      expect(first.duration, const Duration(minutes: 3));
      await _until(() => source.asked.isNotEmpty);
      expect(source.asked, [uriOf(1)]);
      source.release(uriOf(1));
      await _until(() => watching.read().spectrum != null);
      expect(watching.read().spectrum!.frameCount, 3);
      // Kept going for the next song while open.
      await _until(() => source.asked.length == 2);
      expect(source.asked.last, uriOf(2));
      source.release(uriOf(2));
      await _until(() => source.finished.length == 2);
      watching.close();
    });

    test('closing it stops what is being made', () async {
      final watching = container.listen(visualizerFeedProvider, (_, _) {});
      await _until(() => source.asked.isNotEmpty);
      watching.close();
      await _until(() => source.cancels > 0);
      expect(source.finished, isEmpty);
    });

    test('positionAt: estimated from the last player event', () {
      final state = container.read(handlerPlaybackStateProvider);
      final feed = container.read(visualizerFeedProvider);
      expect(feed.advancing, isTrue);
      expect(
        feed.positionAt(state.updateTime.add(const Duration(seconds: 2))),
        const Duration(seconds: 12),
      );
    });
  });
}

extension on VisualizerFeed {
  /// This feed as a player event at [time] would give it.
  VisualizerFeed withTime(DateTime time) => VisualizerFeed(
    updatePosition: updatePosition,
    updateTime: time,
    playing: playing,
    advancing: advancing,
    speed: speed,
    duration: duration,
    spectrum: spectrum,
    waveform: waveform,
  );
}

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

Future<void> _until(bool Function() done) async {
  final watch = Stopwatch()..start();
  while (!done() && watch.elapsed < const Duration(seconds: 5)) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  expect(done(), isTrue);
}

/// Writes a 3-frame spectrum file for each track once released.
final class _FakeSpectrumSource implements SpectrumSource {
  final List<Uri> asked = [];
  final List<Uri> finished = [];
  int cancels = 0;
  final Map<Uri, Completer<void>> _held = {};

  void release(Uri uri) => _held.remove(uri)?.complete();

  @override
  Future<int> make(Uri track, String path) async {
    asked.add(track);
    final gate = _held[track] = Completer<void>();
    await gate.future;
    final bytes = BytesBuilder()
      ..add([0x4F, 0x42, 0x53, 0x50, Spectrum.version, bands, 20, 0])
      ..add([3, 0, 0, 0])
      ..add(List.filled(3 * bands, 200));
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes.toBytes());
    finished.add(track);
    return 3;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    for (final gate in _held.values) {
      gate.completeError(const SpectrumCancelled());
    }
    _held.clear();
  }
}

final class _FakeCurrentTrack extends CurrentTrack {
  _FakeCurrentTrack(this.item);

  final MediaItem item;

  @override
  MediaItem? build() => item;
}

final class _FakePlaybackState extends HandlerPlaybackState {
  @override
  PlaybackState build() => PlaybackState(
    playing: true,
    processingState: AudioProcessingState.ready,
    updatePosition: const Duration(seconds: 10),
    updateTime: DateTime.utc(2026, 12, 3, 9),
  );
}
