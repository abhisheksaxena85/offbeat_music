// WI-033 session 3: the empty Library's access controller (S-72 on Android)
// on the fake music source and an in-memory database: checking, asking,
// a refusal leading to the settings, access coming back, and "Scan this
// phone" filling the library.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/data/source/scan_providers.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_access_controller.dart';

import '../../data/source/fake_music_source.dart';

void main() {
  late AppDatabase db;
  late FakeMusicSource source;
  late Directory artwork;
  late ProviderContainer container;
  late List<LibraryAccessStep> steps;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    source = FakeMusicSource(access: MusicAccess.denied);
    artwork = Directory.systemTemp.createTempSync('library_access_test');
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        musicSourceProvider.overrideWithValue(source),
        artworkCacheProvider.overrideWith((ref) async => ArtworkCache(artwork)),
      ],
    );
    steps = [];
    // Kept alive as the empty Library keeps it.
    container.listen(
      libraryAccessControllerProvider,
      (_, step) => steps.add(step),
      fireImmediately: true,
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    artwork.deleteSync(recursive: true);
  });

  LibraryAccessController controller() =>
      container.read(libraryAccessControllerProvider.notifier);
  LibraryAccessStep step() => container.read(libraryAccessControllerProvider);

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Future<int> trackCount() async => (await db.select(db.tracks).get()).length;

  test('checks access first: no access', () async {
    expect(step(), LibraryAccessStep.checking);
    await settle();
    expect(step(), LibraryAccessStep.noAccess);
    expect(source.requestCount, 0, reason: 'never asks by itself');
  });

  test('with access: ready; "Scan this phone" reads the library', () async {
    source.access = MusicAccess.granted;
    await settle();
    expect(step(), LibraryAccessStep.ready);

    sourceLibrary(12).forEach(source.put);
    await controller().scan();
    expect(step(), LibraryAccessStep.ready);
    expect(steps, contains(LibraryAccessStep.scanning));
    expect(await trackCount(), 12);
  });

  test('"Allow access" granted: scans at once', () async {
    await settle();
    source
      ..answerOnRequest = MusicAccess.granted
      ..put(sourceTrack(1));
    await controller().allow();
    expect(source.requestCount, 1);
    expect(steps, [
      LibraryAccessStep.checking,
      LibraryAccessStep.noAccess,
      LibraryAccessStep.scanning,
      LibraryAccessStep.ready,
    ]);
    expect(await trackCount(), 1);
  });

  test('"Allow access" refused: "Open settings"; access given there is '
      'found on return and scanned', () async {
    await settle();
    source.answerOnRequest = MusicAccess.denied;
    await controller().allow();
    expect(step(), LibraryAccessStep.refused);

    await controller().openSettings();
    expect(source.openSettingsCount, 1);

    // Back without allowing: still refused.
    await controller().recheck();
    expect(step(), LibraryAccessStep.refused);

    // Back after allowing: scans.
    source
      ..access = MusicAccess.granted
      ..put(sourceTrack(7));
    await controller().recheck();
    expect(step(), LibraryAccessStep.ready);
    expect(await trackCount(), 1);
  });

  test('a scan already running (start-up\'s) is not an error', () async {
    source.access = MusicAccess.granted;
    await settle();
    final scanner = await container.read(libraryScannerProvider.future);
    final gate = Completer<void>();
    source.beforeBatch = (_) => gate.future;
    source.put(sourceTrack(3));
    final other = scanner.scan().drain<void>();
    await controller().scan();
    expect(step(), LibraryAccessStep.ready);
    gate.complete();
    await other;
    expect(await trackCount(), 1);
  });

  test('only the matching step acts', () async {
    await settle();
    expect(step(), LibraryAccessStep.noAccess);
    await controller().scan(); // Not ready: nothing.
    expect(step(), LibraryAccessStep.noAccess);
    source.access = MusicAccess.granted;
    await controller().recheck(); // Access came back: scans.
    expect(step(), LibraryAccessStep.ready);
    await controller().allow(); // Not asking any more: nothing.
    expect(source.requestCount, 0);
  });

  // WI-052: access taken away from a library with songs, and given back.
  test('access given back reads only what changed; "Scan this phone" '
      'reads everything', () async {
    source.access = MusicAccess.granted;
    await settle();
    sourceLibrary(5).forEach(source.put);
    await controller().scan();
    expect(source.baselines.last.isEmpty, isTrue, reason: 'full');

    source.access = MusicAccess.revoked;
    await controller().recheck();
    expect(step(), LibraryAccessStep.noAccess);

    source.access = MusicAccess.granted;
    source.put(sourceTrack(6));
    await controller().recheck();
    expect(step(), LibraryAccessStep.ready);
    expect(source.baselines.last.isEmpty, isFalse, reason: 'incremental');
    expect(await trackCount(), 6);
  });

  group('artwork not stored (WI-052)', () {
    ArtworkNotStored flag() =>
        container.read(artworkNotStoredProvider.notifier);
    bool shown() => container.read(artworkNotStoredProvider);
    ScanResult result({required bool full, int notStored = 0}) => ScanResult(
      access: MusicAccess.granted,
      full: full,
      elapsed: Duration.zero,
      artworkNotStored: notStored,
    );

    test('set by a scan that could not store artwork; kept by an '
        'incremental scan; cleared by a full scan that stored it', () {
      expect(shown(), isFalse);
      flag().record(result(full: false, notStored: 2));
      expect(shown(), isTrue);
      flag().record(result(full: false));
      expect(shown(), isTrue);
      flag().record(result(full: true, notStored: 1));
      expect(shown(), isTrue);
      flag().record(result(full: true));
      expect(shown(), isFalse);
    });

    test('the app\'s scanner reports to it', () async {
      source.access = MusicAccess.granted;
      await settle();
      artwork.deleteSync(recursive: true);
      artwork.createSync();
      File('${artwork.path}/small').writeAsStringSync('in the way');
      sourceLibrary(3).forEach(source.put);
      source.pictures[sourceTrack(1).id] = picture('One');
      await controller().scan();
      expect(shown(), isTrue);
    });
  });
}
