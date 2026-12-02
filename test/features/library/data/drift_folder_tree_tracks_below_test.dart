// WI-045: "Play folder" (S-24) plays every track below a folder, in folder
// order (`FolderTree.tracksBelow`), on the seeded library.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_folder_tree.dart';

import 'seeded_library.dart';

void main() {
  late AppDatabase db;
  late DriftFolderTree tree;

  setUp(() async {
    db = await openSeededLibrary();
    tree = DriftFolderTree(db);
  });

  tearDown(() => db.close());

  test('an album folder: its files A to Z, as the folder lists them', () async {
    final path = seedFolderOf(0, 0);
    final contents = await tree.contents(path).first;

    final tracks = await tree.tracksBelow(path);

    expect(tracks, hasLength(10));
    expect(tracks, contents!.tracks);
  });

  test('an artist folder: its album folders A to Z, each in file order, '
      'never a same-named folder on another volume', () async {
    const artist = 'external_primary/Music/Mira Solanke';

    final tracks = await tree.tracksBelow(artist);

    expect(tracks, hasLength(30));
    final folders = tracks.map((t) => t.folderPath).toSet().toList();
    expect(
      folders,
      [
        for (final album in [0, 1, 2]) seedFolderOf(album, 0),
      ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
    );
    for (final folder in folders) {
      final inFolder = [
        for (final t in tracks)
          if (t.folderPath == folder) t,
      ];
      expect(inFolder, (await tree.contents(folder!).first)!.tracks);
    }
  });

  test('a volume\'s Music folder: only that volume\'s tracks, each folder '
      'in one run', () async {
    final tracks = await tree.tracksBelow('external_primary/Music');

    expect(tracks, hasLength(225)); // 22 albums and 5 demos
    final runs = <String>[];
    for (final t in tracks) {
      expect(t.folderPath, startsWith('external_primary/Music/'));
      if (runs.isEmpty || runs.last != t.folderPath) runs.add(t.folderPath!);
    }
    expect(runs.toSet(), hasLength(runs.length));
    expect(await tree.tracksBelow('$seedCard/Music/Demos'), hasLength(5));
  });

  test(
    'an unknown folder has no tracks; a name prefix is not a folder',
    () async {
      expect(await tree.tracksBelow('external_primary/Nope'), isEmpty);
      expect(await tree.tracksBelow('external_primary/Mus'), isEmpty);
    },
  );
}
