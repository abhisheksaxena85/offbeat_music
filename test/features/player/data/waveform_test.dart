// Studio's waveform (WI-036 session 4): the levels scaled for drawing, the
// channel protocol of the Kotlin WaveformPlugin (against a fake plugin), the
// cache on the phone, and the per-track provider (seeded library, fictional
// levels; no audio).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/data/channel_waveform_source.dart';
import 'package:offbeat_music/features/player/data/waveform_cache.dart';
import 'package:offbeat_music/features/player/data/waveform_providers.dart';
import 'package:offbeat_music/features/player/domain/waveform.dart';

import '../../library/data/seeded_library.dart';
import '../presentation/now_playing_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Waveforms.normalise', () {
    test('the loudest level becomes 1; silence stays silent', () {
      expect(Waveforms.normalise([0.1, 0.25, 0.5]), [0.2, 0.5, 1.0]);
      expect(Waveforms.normalise([0, 0, 0]), [0, 0, 0]);
      expect(Waveforms.normalise([]), isEmpty);
      expect(Waveforms.levelCount, 280);
    });
  });

  group('ChannelWaveformSource', () {
    const channel = MethodChannel(ChannelWaveformSource.channelName);
    final calls = <MethodCall>[];
    Object? Function(MethodCall call) answer = (_) => null;

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return answer(call);
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    test('asks for count levels of the URI; keeps the decode time', () async {
      answer = (call) => {
        'levels': [for (var i = 0; i < 4; i++) i / 4],
        'ms': 812,
      };
      final source = ChannelWaveformSource();
      final uri = Uri.parse('content://media/external/audio/media/7');
      expect(await source.levels(uri, count: 4), [0, 0.25, 0.5, 0.75]);
      expect(calls.single.method, 'levels');
      expect(calls.single.arguments, {'uri': uri.toString(), 'count': 4});
      expect(source.lastDecodeTime, const Duration(milliseconds: 812));
    });

    test(
      'a wrong number of levels is an error; plugin errors pass on',
      () async {
        final source = ChannelWaveformSource();
        final uri = Uri.parse('content://media/external/audio/media/7');
        answer = (_) => {
          'levels': [0.5],
          'ms': 1,
        };
        await expectLater(source.levels(uri, count: 4), throwsStateError);
        answer = (_) => throw PlatformException(code: 'decodeFailed');
        await expectLater(
          source.levels(uri, count: 4),
          throwsA(isA<PlatformException>()),
        );
      },
    );
  });

  group('WaveformCache', () {
    late Directory folder;
    late WaveformCache cache;
    final modified = DateTime.utc(2026, 11, 30, 8);

    setUp(() {
      folder = Directory.systemTemp.createTempSync('waveform_cache_test');
      cache = WaveformCache(Directory('${folder.path}/waveforms'));
    });

    tearDown(() => folder.deleteSync(recursive: true));

    test('keeps levels to 1/255; nothing before it is written', () async {
      expect(await cache.read('ms:7', modified), isNull);
      await cache.write('ms:7', modified, [0, 0.5, 1, 2]);
      final read = (await cache.read('ms:7', modified))!;
      expect(read, hasLength(4));
      expect(read[0], 0);
      expect(read[1], closeTo(0.5, 1 / 255));
      expect(read[2], 1);
      expect(read[3], 1, reason: 'kept within 0–1');
      expect(
        cache.folder.listSync().map((f) => f.uri.pathSegments.last),
        everyElement(isNot(endsWith('.part'))),
      );
    });

    test('a changed file is another version; writing it removes the old '
        'one', () async {
      await cache.write('ms:7', modified, [0.5]);
      final later = modified.add(const Duration(hours: 1));
      expect(await cache.read('ms:7', later), isNull);
      await cache.write('ms:7', later, [1]);
      expect(await cache.read('ms:7', modified), isNull);
      expect(await cache.read('ms:7', later), [1]);
      await cache.write('ms:70', later, [0]);
      expect(await cache.read('ms:7', later), [1], reason: 'not ms:70');
    });
  });

  group('trackWaveformProvider', () {
    late ProviderContainer container;
    late FakeWaveforms waveforms;
    late AppDatabase db;

    setUp(() async {
      db = await openSeededLibrary();
      waveforms = FakeWaveforms();
      container = ProviderContainer.test(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          ...waveforms.overrides,
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('made once from the file, scaled, then read from the cache', () async {
      final id = seedTrackId(1, 2);
      final levels = (await container.read(trackWaveformProvider(id).future))!;
      expect(levels, hasLength(Waveforms.levelCount));
      expect(levels.reduce((a, b) => a > b ? a : b), 1);
      expect(waveforms.asked, [Uri.parse(seedTrack(1, 2).uri)]);

      await _cacheWritten();
      container.invalidate(trackWaveformProvider(id));
      final again = (await container.read(trackWaveformProvider(id).future))!;
      expect(waveforms.asked, hasLength(1), reason: 'from the cache');
      for (var i = 0; i < levels.length; i++) {
        expect(again[i], closeTo(levels[i], 1 / 255));
      }
    });

    test('made again when the file changed', () async {
      final id = seedTrackId(1, 3);
      await container.read(trackWaveformProvider(id).future);
      await _cacheWritten();
      final tracks = DriftTrackRepository(db);
      final track = (await tracks.byId(id))!;
      await tracks.save(
        track.copyWith(
          dateModified: track.dateModified.add(const Duration(days: 1)),
        ),
      );
      container.invalidate(trackWaveformProvider(id));
      await container.read(trackWaveformProvider(id).future);
      expect(waveforms.asked, hasLength(2));
    });

    test('none for an unknown track or one that cannot be decoded', () async {
      expect(
        await container.read(
          trackWaveformProvider(MediaId.mediaStore(999999)).future,
        ),
        isNull,
      );
      expect(waveforms.asked, isEmpty);
      waveforms.fail = true;
      expect(
        await container.read(trackWaveformProvider(seedTrackId(2, 0)).future),
        isNull,
      );
    });
  });
}

/// Lets the background cache write finish (real file system).
Future<void> _cacheWritten() =>
    Future<void>.delayed(const Duration(milliseconds: 100));
