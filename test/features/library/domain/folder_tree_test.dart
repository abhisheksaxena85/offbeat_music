// Storage volumes and folder tree values (WI-023).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/folder_tree.dart';

import '../../value_equality.dart';

void main() {
  group('StorageVolume.of', () {
    test('the phone is internal storage, without a number', () {
      final volume = StorageVolume.of('external_primary', ['0b11-1d24']);
      expect(volume.kind, StorageKind.internal);
      expect(volume.number, isNull);
    });

    test('a single card is removable, without a number', () {
      final volume = StorageVolume.of('0b11-1d24', ['0b11-1d24']);
      expect(volume.kind, StorageKind.removable);
      expect(volume.number, isNull);
    });

    test('several removable volumes are numbered in id order', () {
      const ids = ['abcd-0001', '0b11-1d24', 'abcd-0001'];
      expect(StorageVolume.of('0b11-1d24', ids).number, 1);
      expect(StorageVolume.of('abcd-0001', ids).number, 2);
      expect(StorageVolume.of('external_primary', ids).number, isNull);
    });
  });

  test('values compare by every field', () {
    const volume = StorageVolume.new;
    expectValueEquality(
      volume(id: 'x', kind: StorageKind.removable, number: 1),
      volume(id: 'x', kind: StorageKind.removable, number: 1),
      {
        'id': volume(id: 'y', kind: StorageKind.removable, number: 1),
        'kind': volume(id: 'x', kind: StorageKind.internal, number: 1),
        'number': volume(id: 'x', kind: StorageKind.removable),
      },
    );
    const node = FolderNode.new;
    expectValueEquality(
      node(path: 'a/b', trackCount: 3, folderCount: 1, soleArtist: 'A'),
      node(path: 'a/b', trackCount: 3, folderCount: 1, soleArtist: 'A'),
      {
        'path': node(
          path: 'a/c',
          trackCount: 3,
          folderCount: 1,
          soleArtist: 'A',
        ),
        'trackCount': node(
          path: 'a/b',
          trackCount: 4,
          folderCount: 1,
          soleArtist: 'A',
        ),
        'folderCount': node(
          path: 'a/b',
          trackCount: 3,
          folderCount: 2,
          soleArtist: 'A',
        ),
        'soleArtist': node(path: 'a/b', trackCount: 3, folderCount: 1),
      },
    );
    final internal = volume(id: 'external_primary', kind: StorageKind.internal);
    final top = node(path: 'external_primary', trackCount: 3, folderCount: 1);
    const root = FolderRoot.new;
    expectValueEquality(
      root(volume: internal, folder: top),
      root(volume: internal, folder: top),
      {
        'volume': root(
          volume: volume(id: 'external_primary', kind: StorageKind.removable),
          folder: top,
        ),
        'folder': root(
          volume: internal,
          folder: node(path: 'external_primary', trackCount: 4, folderCount: 1),
        ),
      },
    );
    const contents = FolderContents.new;
    expectValueEquality(
      contents(
        volume: internal,
        path: 'external_primary',
        folders: [top],
        tracks: const [],
      ),
      contents(
        volume: internal,
        path: 'external_primary',
        folders: [top],
        tracks: const [],
      ),
      {
        'path': contents(
          volume: internal,
          path: 'external_primary/M',
          folders: [top],
          tracks: const [],
        ),
        'folders': contents(
          volume: internal,
          path: 'external_primary',
          folders: const [],
          tracks: const [],
        ),
      },
    );
  });

  test('a node is named by its last segment', () {
    const node = FolderNode(
      path: 'external_primary/Music/Low Tide Radio',
      trackCount: 8,
      folderCount: 0,
    );
    expect(node.name, 'Low Tide Radio');
  });

  test('contents name the folders below the volume, for the crumbs', () {
    const volume = StorageVolume(id: '0b11-1d24', kind: StorageKind.removable);
    FolderContents at(String path) => FolderContents(
      volume: volume,
      path: path,
      folders: const [],
      tracks: const [],
    );
    expect(at('0b11-1d24/Music/Albums').namesBelowVolume, ['Music', 'Albums']);
    expect(at('0b11-1d24').namesBelowVolume, isEmpty);
  });
}
