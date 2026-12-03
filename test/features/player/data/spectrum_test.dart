// WI-059: the visualizer's spectrum on the Dart side — the file format
// (version check), the reader's lookup with interpolation, the cache, the
// channel protocol, and the scheduling (playing first, next after,
// cancelled when skipped). The Kotlin side (FFT, bands, frame count) is
// tested in android/app/src/test/.../player/SpectrumTest.kt.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/data/channel_spectrum_source.dart';
import 'package:offbeat_music/features/player/data/play_queue.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/data/spectrum_cache.dart';
import 'package:offbeat_music/features/player/data/spectrum_providers.dart';
import 'package:offbeat_music/features/player/data/spectrum_scheduler.dart';
import 'package:offbeat_music/features/player/domain/spectrum.dart';

/// A spectrum file as the Kotlin plugin writes it: [frames] frames whose
/// band b of frame k is `value(k, b)`.
Uint8List spectrumFile(
  int frames, {
  int Function(int frame, int band)? value,
  int version = Spectrum.version,
}) {
  final bytes = BytesBuilder()
    ..add([0x4F, 0x42, 0x53, 0x50, version, 24, 20, 0])
    ..add(
      (ByteData(4)..setUint32(0, frames, Endian.little)).buffer.asUint8List(),
    );
  for (var k = 0; k < frames; k++) {
    for (var b = 0; b < 24; b++) {
      bytes.addByte(value?.call(k, b) ?? (k * 10 + b) % 256);
    }
  }
  return bytes.toBytes();
}

/// Makes spectrum files as the plugin would, holding each until released.
final class FakeSpectrumSource implements SpectrumSource {
  final List<Uri> asked = [];
  final List<Uri> finished = [];
  int cancels = 0;
  bool fail = false;
  bool hold = false;
  final Map<Uri, Completer<void>> _held = {};

  /// Lets [uri]'s spectrum be written.
  void release(Uri uri) => _held.remove(uri)?.complete();

  @override
  Future<int> make(Uri track, String path) async {
    asked.add(track);
    if (hold) {
      final gate = _held[track] = Completer<void>();
      await gate.future;
    }
    if (fail) throw PlatformException(code: 'decodeFailed');
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(spectrumFile(3));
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

MediaId track(int n) => MediaId.mediaStore(n);
Uri uriOf(int n) => Uri.parse('content://media/external/audio/media/$n');
final DateTime modified = DateTime.utc(2026, 11, 2);

/// Lets the scheduler's file work and futures run (for checks that
/// nothing more happens).
Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

/// Waits until [done] holds (up to 5 s), so the checks do not depend on
/// how fast files are written on a loaded machine.
Future<void> until(bool Function() done) async {
  final watch = Stopwatch()..start();
  while (!done() && watch.elapsed < const Duration(seconds: 5)) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  expect(done(), isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Spectrum file', () {
    test('reads frames and bands back', () {
      final spectrum = Spectrum.decode(spectrumFile(4))!;
      expect(spectrum.frameCount, 4);
      expect(spectrum.values.length, 4 * Spectrum.bands);
      expect(spectrum.values[2 * 24 + 5], 25);
      expect(spectrum.duration, const Duration(milliseconds: 200));
    });

    test('another version, magic or a cut file reads as none', () {
      expect(Spectrum.decode(spectrumFile(4, version: 2)), isNull);
      expect(Spectrum.decode(spectrumFile(4, version: 0)), isNull);
      final file = spectrumFile(4);
      expect(Spectrum.decode(Uint8List.fromList([...file]..[0] = 0)), isNull);
      expect(Spectrum.decode(Uint8List.sublistView(file, 0, 50)), isNull);
      expect(Spectrum.decode(Uint8List(5)), isNull);
      expect(Spectrum.decode(spectrumFile(0))!.frameCount, 0);
    });
  });

  group('Spectrum.sample', () {
    // Band b of frame k = 10k + b: frame k sits at k/20 + 1/40 s.
    final spectrum = Spectrum.decode(spectrumFile(4))!;
    final out = List<double>.filled(24, -1);

    test('a frame\'s middle gives its values', () {
      spectrum.sample(const Duration(milliseconds: 75), out);
      expect(out[0], closeTo(10 / 255, 1e-9));
      expect(out[23], closeTo(33 / 255, 1e-9));
    });

    test('between two middles, a straight line', () {
      // 87.5 ms: a quarter of the way from frame 1 to frame 2.
      spectrum.sample(const Duration(microseconds: 87500), out);
      expect(out[0], closeTo(12.5 / 255, 1e-9));
      spectrum.sample(const Duration(milliseconds: 100), out);
      expect(out[3], closeTo(18 / 255, 1e-9));
    });

    test('before the first middle and past the last, the end frames', () {
      spectrum.sample(Duration.zero, out);
      expect(out[1], closeTo(1 / 255, 1e-9));
      spectrum.sample(const Duration(minutes: 9), out);
      expect(out[1], closeTo(31 / 255, 1e-9));
    });

    test('no frames give zeros', () {
      Spectrum.decode(spectrumFile(0))!.sample(Duration.zero, out);
      expect(out, everyElement(0));
    });

    test('60 samples a second move smoothly', () {
      final values = <double>[];
      for (var ms = 25; ms <= 175; ms += 16) {
        spectrum.sample(Duration(milliseconds: ms), out);
        values.add(out[0]);
      }
      for (var i = 1; i < values.length; i++) {
        expect(values[i], greaterThanOrEqualTo(values[i - 1]));
        expect(values[i] - values[i - 1], lessThan(4 / 255));
      }
    });
  });

  group('SpectrumCache', () {
    late Directory temp;
    late SpectrumCache cache;
    setUp(() {
      temp = Directory.systemTemp.createTempSync('offbeat_spectra');
      cache = SpectrumCache(Directory('${temp.path}/spectra'));
    });
    tearDown(() => temp.deleteSync(recursive: true));

    test('round trip; a changed file or an old format reads as none', () async {
      final id = track(7).value;
      expect(await cache.read(id, modified), isNull);
      final path = await cache.prepare(id, modified);
      await File(path).writeAsBytes(spectrumFile(5));
      expect((await cache.read(id, modified))!.frameCount, 5);
      expect(
        await cache.read(id, modified.add(const Duration(seconds: 1))),
        isNull,
      );
      await File(path).writeAsBytes(spectrumFile(5, version: 99));
      expect(await cache.read(id, modified), isNull);
    });

    test(
      'prepare removes the track\'s other versions, not other tracks\'',
      () async {
        final old = File(
          await cache.prepare(track(7).value, DateTime.utc(2020)),
        )..writeAsBytesSync(spectrumFile(1));
        final half = File('${old.path}.part')..writeAsBytesSync([1]);
        final other = File(await cache.prepare(track(70).value, modified))
          ..writeAsBytesSync(spectrumFile(1));
        final path = await cache.prepare(track(7).value, modified);
        expect(old.existsSync(), isFalse);
        expect(half.existsSync(), isFalse);
        expect(other.existsSync(), isTrue);
        expect(path, cache.fileFor(track(7).value, modified).path);
      },
    );

    test('size and clear', () async {
      expect(await cache.sizeBytes(), 0);
      File(await cache.prepare(track(1).value, modified))
          .writeAsBytesSync(spectrumFile(10));
      expect(await cache.sizeBytes(), 12 + 240);
      await cache.clear();
      expect(cache.folder.existsSync(), isFalse);
      expect(await cache.sizeBytes(), 0);
    });
  });

  group('ChannelSpectrumSource', () {
    const channel = MethodChannel(ChannelSpectrumSource.channelName);
    final calls = <MethodCall>[];
    Object? Function(MethodCall call)? answer;
    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return answer?.call(call);
          });
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    test('make sends the URI and path, answers the frame count', () async {
      answer = (_) => {'frames': 6000, 'ms': 2961};
      final source = ChannelSpectrumSource();
      expect(await source.make(uriOf(3), '/cache/spectra/ms_3_1'), 6000);
      expect(calls.single.method, 'spectrum');
      expect(calls.single.arguments, {
        'uri': uriOf(3).toString(),
        'path': '/cache/spectra/ms_3_1',
      });
      expect(source.lastMakeTime, const Duration(milliseconds: 2961));
    });

    test('cancelled answers SpectrumCancelled; other errors pass', () async {
      final source = ChannelSpectrumSource();
      answer = (_) => throw PlatformException(code: 'cancelled');
      await expectLater(
        source.make(uriOf(3), '/p'),
        throwsA(isA<SpectrumCancelled>()),
      );
      answer = (_) => throw PlatformException(code: 'decodeFailed');
      await expectLater(
        source.make(uriOf(3), '/p'),
        throwsA(isA<PlatformException>()),
      );
      answer = (_) => {'ms': 1};
      await expectLater(source.make(uriOf(3), '/p'), throwsStateError);
      answer = (_) => null;
      await source.cancel();
      expect(calls.last.method, 'cancelSpectrum');
    });
  });

  group('SpectrumScheduler', () {
    late Directory temp;
    late SpectrumCache cache;
    late FakeSpectrumSource source;
    late SpectrumScheduler scheduler;
    final known = <MediaId>{track(1), track(2), track(3)};

    setUp(() {
      temp = Directory.systemTemp.createTempSync('offbeat_spectra');
      cache = SpectrumCache(Directory('${temp.path}/spectra'));
      source = FakeSpectrumSource();
      scheduler = SpectrumScheduler(
        source: source,
        cache: Future.value(cache),
        track: (id) async => known.contains(id)
            ? (uri: uriOf(int.parse(id.sourceId)), modified: modified)
            : null,
      );
    });
    tearDown(() {
      scheduler.dispose();
      temp.deleteSync(recursive: true);
    });

    test('the playing song first, then the next', () async {
      source.hold = true;
      scheduler.want([track(1), track(2)]);
      await until(() => source.asked.isNotEmpty);
      await settle();
      expect(source.asked, [uriOf(1)]);
      source.release(uriOf(1));
      await until(() => source.asked.length == 2);
      expect(source.asked, [uriOf(1), uriOf(2)]);
      source.release(uriOf(2));
      await until(() => source.finished.length == 2);
      expect(source.finished, [uriOf(1), uriOf(2)]);
      expect(await cache.read(track(2).value, modified), isNotNull);
    });

    test('a skipped song is cancelled and the new one made', () async {
      source.hold = true;
      scheduler.want([track(1), track(2)]);
      await until(() => source.asked.isNotEmpty);
      // Skip: 2 plays now, 3 is next.
      scheduler.want([track(2), track(3)]);
      await until(() => source.asked.length == 2);
      expect(source.cancels, 1);
      expect(source.asked, [uriOf(1), uriOf(2)]);
      source.release(uriOf(2));
      await until(() => source.asked.length == 3);
      source.release(uriOf(3));
      await until(() => source.finished.length == 2);
      expect(source.finished, [uriOf(2), uriOf(3)]);
      expect(await cache.read(track(1).value, modified), isNull);
    });

    test('the next song becoming the playing one is not cancelled', () async {
      source.hold = true;
      scheduler.want([track(1), track(2)]);
      await until(() => source.asked.isNotEmpty);
      source.release(uriOf(1));
      await until(() => source.asked.length == 2);
      // 2 is being made; it starts playing.
      scheduler.want([track(2), track(3)]);
      await settle();
      expect(source.cancels, 0);
    });

    test('a cached spectrum is not made again', () async {
      scheduler.want([track(1)]);
      await until(() => source.finished.isNotEmpty);
      scheduler.want(const []);
      scheduler.want([track(1)]);
      await settle();
      expect(source.asked, [uriOf(1)]);
      expect((await scheduler.spectrumOf(track(1)))!.frameCount, 3);
    });

    test('spectrumOf waits for a wanted song, null for others', () async {
      source.hold = true;
      scheduler.want([track(1)]);
      final pending = scheduler.spectrumOf(track(1));
      expect(await scheduler.spectrumOf(track(2)), isNull);
      await until(() => source.asked.isNotEmpty);
      source.release(uriOf(1));
      expect((await pending)!.frameCount, 3);
    });

    test('a waiter gets null when its song is skipped', () async {
      source.hold = true;
      scheduler.want([track(1)]);
      final pending = scheduler.spectrumOf(track(1));
      await until(() => source.asked.isNotEmpty);
      scheduler.want([track(2)]);
      expect(await pending, isNull);
    });

    test('a song that cannot be decoded or is unknown gives null', () async {
      source.fail = true;
      scheduler.want([track(1), track(9)]);
      expect(await scheduler.spectrumOf(track(1)), isNull);
      expect(await scheduler.spectrumOf(track(9)), isNull);
      await settle();
      // Not tried again while it stays wanted.
      expect(source.asked, [uriOf(1)]);
    });

    test('made again after Clear cache', () async {
      scheduler.want([track(1)]);
      await until(() => source.finished.isNotEmpty);
      await cache.clear();
      expect((await scheduler.spectrumOf(track(1)))!.frameCount, 3);
      expect(source.asked, [uriOf(1), uriOf(1)]);
    });

    test('dispose cancels and answers waiters', () async {
      source.hold = true;
      scheduler.want([track(1)]);
      final pending = scheduler.spectrumOf(track(1));
      await until(() => source.asked.isNotEmpty);
      scheduler.dispose();
      expect(await pending, isNull);
      expect(source.cancels, 1);
    });
  });

  group('providers', () {
    late Directory temp;
    late FakeSpectrumSource source;
    late ProviderContainer container;
    MediaItem item(int n) => MediaItem(id: track(n).value, title: 'Song $n');

    setUp(() {
      temp = Directory.systemTemp.createTempSync('offbeat_spectra');
      source = FakeSpectrumSource()..hold = true;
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
          upNextProvider.overrideWithValue([
            QueueEntry(1, item(2)),
            QueueEntry(2, item(3)),
          ]),
        ],
      );
    });
    tearDown(() {
      container.dispose();
      temp.deleteSync(recursive: true);
    });

    test('wanted: the playing song, then the next', () {
      expect(container.read(spectrumWantedIdsProvider), [track(1), track(2)]);
    });

    test('nothing is made until watched; unwatched, it stops', () async {
      await settle();
      expect(source.asked, isEmpty);
      final watching = container.listen(spectrumSchedulingProvider, (_, _) {});
      await until(() => source.asked.isNotEmpty);
      expect(source.asked, [uriOf(1)]);
      watching.close();
      await until(() => source.cancels == 1);
    });

    test('trackSpectrum: the playing song\'s spectrum once made', () async {
      final watching = container.listen(
        trackSpectrumProvider(track(1)).future,
        (_, _) {},
      );
      await until(() => source.asked.isNotEmpty);
      expect(source.asked, [uriOf(1)]);
      source.release(uriOf(1));
      expect((await watching.read())!.frameCount, 3);
      watching.close();
    });
  });
}

final class _FakeCurrentTrack extends CurrentTrack {
  _FakeCurrentTrack(this.item);

  final MediaItem item;

  @override
  MediaItem? build() => item;
}
