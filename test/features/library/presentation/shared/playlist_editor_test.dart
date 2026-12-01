// WI-035 session 2: what New / Edit playlist save (S-63): names trimmed
// and never blank, a blank description is none, a picked cover is copied
// into the cover store and the one it replaces is deleted; the store only
// deletes its own files. On an in-memory database and a temporary folder.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';

void main() {
  late AppDatabase db;
  late Directory root;
  late PlaylistCoverStore covers;
  late PlaylistEditing editing;
  late DriftPlaylistRepository playlists;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    root = Directory.systemTemp.createTempSync('offbeat_covers');
    var tick = 0;
    covers = PlaylistCoverStore(
      () async => root,
      clock: () => DateTime.utc(2026, 12, 2).add(Duration(seconds: tick++)),
    );
    playlists = DriftPlaylistRepository(db);
    editing = PlaylistEditing(playlists, covers);
  });

  tearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });

  /// A picked picture outside the store (the picker's temporary copy).
  File picked(String name) =>
      File('${root.path}/$name')..writeAsBytesSync([1, 2, 3]);

  test('nameOf: trimmed; blank is null', () {
    expect(PlaylistEditing.nameOf('  Sunday cooking '), 'Sunday cooking');
    expect(PlaylistEditing.nameOf('   '), isNull);
    expect(PlaylistEditing.nameOf(''), isNull);
  });

  test('create: trimmed name, a blank description is none, no cover', () async {
    final made = await editing.create(
      name: ' Sunday cooking ',
      description: ' ',
    );
    expect(made.name, 'Sunday cooking');
    expect(made.description, isNull);
    expect(made.coverPath, isNull);
    expect((await playlists.byId(made.id))?.name, 'Sunday cooking');
  });

  test('create with a blank name throws and stores nothing', () async {
    await expectLater(editing.create(name: '  '), throwsArgumentError);
    expect(await playlists.all(), isEmpty);
  });

  test('a picked cover is copied into the store (extension kept)', () async {
    final source = picked('IMG_1.PNG');
    final made = await editing.create(name: 'Late', pickedCover: source.path);
    final cover = made.coverPath!;
    expect(cover, startsWith('${root.path}/${PlaylistCoverStore.folderName}/'));
    expect(cover, endsWith('.png'));
    expect(File(cover).readAsBytesSync(), [1, 2, 3]);
    expect(source.existsSync(), isTrue, reason: "the picker's file is left");
  });

  test('save: new name and description; a new cover replaces the old one, '
      'which is deleted', () async {
    final made = await editing.create(
      name: 'Late',
      pickedCover: picked('a.jpg').path,
    );
    final saved = (await editing.save(
      made,
      name: 'Later',
      description: 'Slow ones',
      pickedCover: picked('b.jpg').path,
    ))!;
    expect(saved.name, 'Later');
    expect(saved.description, 'Slow ones');
    expect(saved.coverPath, isNot(made.coverPath));
    expect(File(saved.coverPath!).existsSync(), isTrue);
    expect(File(made.coverPath!).existsSync(), isFalse);
  });

  test('save with keepDescription (Simple rename) keeps the description and '
      'the cover', () async {
    final made = await editing.create(
      name: 'Late',
      description: 'Slow ones',
      pickedCover: picked('a.jpg').path,
    );
    final saved = (await editing.save(
      made,
      name: 'Night',
      keepDescription: true,
    ))!;
    expect(saved.description, 'Slow ones');
    expect(saved.coverPath, made.coverPath);
    expect(File(made.coverPath!).existsSync(), isTrue);
  });

  test(
    'save of a deleted playlist: null, and the copied cover is removed',
    () async {
      final made = await editing.create(name: 'Late');
      await playlists.delete(made.id);
      final saved = await editing.save(
        made,
        name: 'Later',
        pickedCover: picked('c.jpg').path,
      );
      expect(saved, isNull);
      final folder = Directory('${root.path}/${PlaylistCoverStore.folderName}');
      expect(folder.listSync(), isEmpty);
    },
  );

  test('the store deletes only its own files', () async {
    final outside = picked('outside.jpg');
    await covers.discard(outside.path);
    await covers.discard(null);
    await covers.discard('${root.path}/${PlaylistCoverStore.folderName}/gone');
    expect(outside.existsSync(), isTrue);
  });
}
