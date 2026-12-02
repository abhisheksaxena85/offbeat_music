// WI-045: the library scanner follows the folder rules (S-24 include /
// exclude): tracks in a folder left out are not stored, stored ones are
// removed, and a folder taken back in comes back with the next scan.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_folder_repository.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/domain/folder_rules.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import 'fake_music_source.dart';

const _keep = 'external_primary/Music/Keep';
const _out = 'external_primary/Music/Out';

void main() {
  late AppDatabase db;
  late FakeMusicSource source;
  late Directory temp;
  late LibraryScanner scanner;
  var rules = FolderRules.none;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    source = FakeMusicSource();
    temp = await Directory.systemTemp.createTemp('folder_rules_scan');
    rules = FolderRules.none;
    scanner = LibraryScanner(
      db,
      source,
      artwork: ArtworkCache(temp),
      folderRules: () => rules,
    );
    for (var id = 1; id <= 4; id++) {
      source.put(sourceTrack(id, folderPath: _keep));
    }
    for (var id = 5; id <= 7; id++) {
      source.put(sourceTrack(id, folderPath: _out));
    }
    source.put(sourceTrack(8, folderPath: '$_out/Live'));
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  Future<ScanResult> scan() async =>
      ((await scanner.scan().toList()).last as ScanFinished).result;

  Future<Set<int>> storedIds() async => {
    for (final t in await DriftTrackRepository(db).all())
      int.parse(t.id.sourceId),
  };

  test('a first scan leaves out the excluded folder and those below', () async {
    rules = const FolderRules(excluded: {_out});

    final result = await scan();

    expect(await storedIds(), {1, 2, 3, 4});
    expect(result.added, 4);
    expect(result.leftOut, 4);
    final folders = {
      for (final f in await DriftFolderRepository(db).all()) f.path,
    };
    expect(folders, isNot(contains(_out)));
    expect(folders, isNot(contains('$_out/Live')));
    expect(folders, contains(_keep));
  });

  test('leaving a folder out removes its stored tracks with the next '
      '(incremental) scan; taking it back brings them back', () async {
    await scan();
    expect(await storedIds(), {1, 2, 3, 4, 5, 6, 7, 8});

    rules = const FolderRules(excluded: {_out});
    var result = await scan();
    expect(result.full, isFalse);
    expect(result.removed, 4);
    expect(await storedIds(), {1, 2, 3, 4});
    expect(await DriftFolderRepository(db).byPath(_out), isNull);

    rules = FolderRules.none;
    result = await scan();
    expect(result.added, 4);
    expect(await storedIds(), {1, 2, 3, 4, 5, 6, 7, 8});
  });

  test('items left out are not read again by the same scanner while they '
      'are unchanged; a full scan reads them', () async {
    rules = const FolderRules(excluded: {_out});
    expect((await scan()).leftOut, 4);

    var result = await scan();
    expect(result.leftOut, 0);
    expect(result.added + result.updated + result.removed, 0);
    expect(
      source.baselines.last.dateModified.keys,
      contains(MediaId.mediaStore(5)),
    );

    result = (((await scanner.scan(full: true).toList()).last) as ScanFinished)
        .result;
    expect(result.leftOut, 4);
    expect(await storedIds(), {1, 2, 3, 4});
  });

  test('included folders keep only their music', () async {
    rules = const FolderRules(included: {'$_out/Live'});

    await scan();

    expect(await storedIds(), {8});
  });

  test('a stored track moved into an excluded folder is removed', () async {
    await scan();
    rules = const FolderRules(excluded: {_out});
    await scan();
    source.put(
      sourceTrack(
        2,
        folderPath: _out,
        dateModified: DateTime.utc(2026, 12, 2, 9),
      ),
    );

    final result = await scan();

    expect(result.leftOut, 1);
    expect(await storedIds(), {1, 3, 4});
    expect(await DriftTrackRepository(db).byId(MediaId.mediaStore(2)), isNull);
  });

  test('without folder rules every track is kept', () async {
    final plain = LibraryScanner(db, source, artwork: ArtworkCache(temp));

    await plain.scan().drain<void>();

    expect(await storedIds(), hasLength(8));
  });
}
