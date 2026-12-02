// WI-045: including / excluding a folder stores the rules and updates the
// library with a scan (S-24, Simple's Music folders sheet): the app's own
// scanner provider on an in-memory database and a fake source.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/folder_choices.dart';
import 'package:offbeat_music/features/library/data/source/scan_providers.dart';
import 'package:offbeat_music/features/library/domain/folder_rules.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';

import '../../../settings/support.dart';
import 'fake_music_source.dart';

const _keep = 'external_primary/Music/Keep';
const _out = 'external_primary/Music/Out';

void main() {
  late AppDatabase db;
  late FakeMusicSource source;
  late Directory temp;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    source = FakeMusicSource();
    temp = await Directory.systemTemp.createTemp('folder_choices_test');
    for (var id = 1; id <= 3; id++) {
      source.put(sourceTrack(id, folderPath: _keep));
    }
    for (var id = 4; id <= 5; id++) {
      source.put(sourceTrack(id, folderPath: _out));
    }
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  Future<ProviderContainer> container({SettingsRepository? settings}) async {
    final c = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          settings ?? await freshStore(),
        ),
        appDatabaseProvider.overrideWithValue(db),
        musicSourceProvider.overrideWithValue(source),
        artworkCacheProvider.overrideWith((ref) async => ArtworkCache(temp)),
        folderUpdateRetryDelayProvider.overrideWithValue(
          const Duration(milliseconds: 5),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<Set<int>> storedIds() async => {
    for (final t in await DriftTrackRepository(db).all())
      int.parse(t.id.sourceId),
  };

  test('leaving a folder out stores the rule, then scans without it; taking '
      'it back scans it back in', () async {
    final c = await container();
    await (await c.read(libraryScannerProvider.future)).scan().drain<void>();
    expect(await storedIds(), {1, 2, 3, 4, 5});

    await c
        .read(folderChoicesProvider.notifier)
        .setIncluded(_out, include: false);

    expect(c.read(excludedFoldersSettingProvider), {_out});
    expect(c.read(folderChoicesProvider), const FolderRules(excluded: {_out}));
    expect(await storedIds(), {1, 2, 3});

    await c
        .read(folderChoicesProvider.notifier)
        .setIncluded(_out, include: true);

    expect(c.read(excludedFoldersSettingProvider), isEmpty);
    expect(await storedIds(), {1, 2, 3, 4, 5});
  });

  test(
    'the rules last after a restart and the next scan follows them',
    () async {
      var c = await container();
      await c
          .read(folderChoicesProvider.notifier)
          .setIncluded(_out, include: false);
      c.dispose();

      final restarted = await restartApp();
      expect(restarted.excludedFolders, {_out});
      c = await container(settings: restarted);
      await (await c.read(libraryScannerProvider.future)).scan().drain<void>();
      expect(await storedIds(), {1, 2, 3});
    },
  );

  test('while another scan runs, the update waits for it, then scans with '
      'the new rules', () async {
    final c = await container();
    final scanner = await c.read(libraryScannerProvider.future);
    // A scan that has read the old rules and is held part-way.
    final gate = Completer<void>();
    final running = scanner.scan().asyncMap((event) async {
      await gate.future;
      return event;
    }).drain<void>();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    var done = false;
    final update = c
        .read(folderChoicesProvider.notifier)
        .setIncluded(_out, include: false)
        .then((_) => done = true);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(done, isFalse);
    expect(c.read(excludedFoldersSettingProvider), {_out});

    gate.complete();
    await running;
    await update;
    expect(await storedIds(), {1, 2, 3});
  });

  test('a store that refuses the rule throws and scans nothing', () async {
    final refusing = SharedPreferencesSettingsRepository(
      RefusingPreferences(const {}),
    );
    final c = await container(settings: refusing);
    await expectLater(
      c.read(folderChoicesProvider.notifier).setIncluded(_out, include: false),
      throwsA(isA<SettingsWriteException>()),
    );
    expect(await storedIds(), isEmpty);
  });

  test('the same choice again changes nothing', () async {
    final c = await container();
    await c
        .read(folderChoicesProvider.notifier)
        .setIncluded(_keep, include: true);
    expect(c.read(folderChoicesProvider), FolderRules.none);
    expect(await storedIds(), isEmpty);
  });
}
