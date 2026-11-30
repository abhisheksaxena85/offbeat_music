// The folder tree on the seeded library (WI-023, AC1). The seed has
// `Music/Demos` on internal storage and on a card: two volumes holding the
// same relative path.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_folder_tree.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';
import 'package:offbeat_music/features/library/domain/folder_tree.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';

import 'seeded_library.dart';

void main() {
  late AppDatabase db;
  late DriftFolderTree tree;

  setUp(() async {
    db = await openSeededLibrary();
    tree = DriftFolderTree(db);
  });

  tearDown(() => db.close());

  // Adds a track in [folder] (and the folder rows the scanner would add).
  Future<void> addTrackIn(String folder, int id) async {
    final track = seedTrack(0, 0).copyWith(
      id: MediaId.mediaStore(id),
      uri: 'content://media/external/audio/media/$id',
      folderPath: folder,
    );
    final row = trackRowFor(track);
    await db.into(db.tracks).insert(row);
    for (final folderRow in LibraryCollections.of([row]).folders.values) {
      await db.into(db.folders).insertOnConflictUpdate(folderRow);
    }
  }

  test('one root per volume: internal storage first, never a raw id', () async {
    final roots = await tree.roots().first;

    expect(
      [for (final r in roots) r.volume],
      [
        const StorageVolume(id: 'external_primary', kind: StorageKind.internal),
        const StorageVolume(id: seedCard, kind: StorageKind.removable),
      ],
    );
    expect([for (final r in roots) r.folder.trackCount], [225, 15]);
    expect([for (final r in roots) r.folder.folderCount], [1, 1]);
    expect(roots.first.folder.soleArtist, isNull);
  });

  test('several removable volumes are numbered', () async {
    await addTrackIn('abcd-0001/Music', 6000);

    final roots = await tree.roots().first;

    expect(
      [for (final r in roots) (r.volume.id, r.volume.number)],
      [('external_primary', null), (seedCard, 1), ('abcd-0001', 2)],
    );
  });

  test('a folder lists its subfolders A–Z with what is below them', () async {
    final music = await tree.contents('external_primary/Music').first;

    expect(music!.volume.kind, StorageKind.internal);
    expect(music.namesBelowVolume, ['Music']);
    expect(
      [for (final f in music.folders) f.name],
      [
        'Brass Monsoon',
        'Demos',
        'Élan Vital',
        'Halden Reyes',
        'Juno Varela',
        'Little Ember Choir',
        'Mira Solanke',
        'okonkwo bell',
        'The Slow Tuesdays',
      ],
    );
    final mira = music.folders.firstWhere((f) => f.name == 'Mira Solanke');
    expect(
      (mira.trackCount, mira.folderCount, mira.soleArtist),
      (30, 3, 'Mira Solanke'),
    );
    expect(music.tracks, isEmpty);
  });

  test('the same relative path on two volumes stays two folders', () async {
    final internal = await tree.contents('external_primary/Music/Demos').first;
    final card = await tree.contents('$seedCard/Music/Demos').first;

    expect(internal!.volume.kind, StorageKind.internal);
    expect(card!.volume.kind, StorageKind.removable);
    expect(card.namesBelowVolume, internal.namesBelowVolume);
    expect(
      [for (final t in internal.tracks) t.id],
      [for (var n = 0; n < 5; n++) seedTrackId(22, n)],
    );
    expect(
      [for (final t in card.tracks) t.id],
      [for (var n = 5; n < 10; n++) seedTrackId(22, n)],
    );

    final cardMusic = await tree.contents('$seedCard/Music').first;
    expect(
      [for (final f in cardMusic!.folders) (f.name, f.trackCount)],
      [('Demos', 5), ('Little Ember Choir', 10)],
    );
  });

  test('a folder with a similar name is not counted as below', () async {
    await addTrackIn('external_primary/Music/Demos 2', 6001);
    await addTrackIn('external_primary/Music/Demos%', 6002);

    final music = await tree.contents('external_primary/Music').first;

    final demos = music!.folders.firstWhere((f) => f.name == 'Demos');
    expect((demos.trackCount, demos.folderCount), (5, 0));
    expect([
      for (final f in music.folders) f.name,
    ], containsAllInOrder(['Demos', 'Demos 2', 'Demos%']));
  });

  test('the sole artist reflects tag edits', () async {
    final updates = tree
        .contents('external_primary/Music')
        .map((c) => c!.folders.firstWhere((f) => f.name == 'Demos').soleArtist);
    final expectation = expectLater(
      updates,
      emitsInOrder(['Little Ember Choir', null]),
    );
    await Future<void>.delayed(Duration.zero);
    await DriftTrackRepository(db).saveOverride(
      TagOverride(
        trackId: seedTrackId(22, 0),
        artist: 'Guest Singer',
        updatedAt: seedPlaysStart,
      ),
    );
    await expectation;
  });

  test('an unknown folder has no contents', () async {
    expect(await tree.contents('external_primary/Nowhere').first, isNull);
  });
}
