import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import 'fake_music_source.dart' show picture;

void main() {
  late Directory temp;
  late ArtworkCache cache;
  final album = MediaId.mediaStore(30);

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('artwork_cache_test');
    cache = ArtworkCache(Directory('${temp.path}/artwork'));
  });

  tearDown(() => temp.delete(recursive: true));

  Future<String?> textOf(MediaId id, ArtworkSize size) async {
    final file = await cache.find(id, size);
    return file == null ? null : String.fromCharCodes(await file.readAsBytes());
  }

  test('one file per size and album, named from the album id', () {
    expect(
      cache.fileFor(album, ArtworkSize.small).path,
      '${temp.path}/artwork/small/ms_30',
    );
    expect(
      cache.fileFor(album, ArtworkSize.large).path,
      '${temp.path}/artwork/large/ms_30',
    );
  });

  test('put keeps both sizes, and a later put replaces them', () async {
    expect(await cache.find(album, ArtworkSize.small), isNull);

    await cache.put(album, picture('First'));
    expect(await textOf(album, ArtworkSize.small), 'First small');
    expect(await textOf(album, ArtworkSize.large), 'First large');

    await cache.put(album, picture('Second'));
    expect(await textOf(album, ArtworkSize.small), 'Second small');
    expect(await textOf(album, ArtworkSize.large), 'Second large');

    // Only the two thumbnails: no part-written files left behind.
    final files = await temp
        .list(recursive: true)
        .where((e) => e is File)
        .map((e) => e.path.substring(temp.path.length))
        .toList();
    expect(files..sort(), ['/artwork/large/ms_30', '/artwork/small/ms_30']);
  });

  test('remove deletes both sizes and ignores albums without any', () async {
    final other = MediaId.mediaStore(31);
    await cache.put(album, picture('Kept'));
    await cache.put(other, picture('Gone'));

    await cache.remove([other, MediaId.mediaStore(99)]);

    expect(await cache.find(other, ArtworkSize.small), isNull);
    expect(await cache.find(other, ArtworkSize.large), isNull);
    expect(await textOf(album, ArtworkSize.large), 'Kept large');
  });

  test('remove on an empty cache does nothing', () async {
    await cache.remove([album]);
    expect(await cache.root.exists(), isFalse);
  });

  // WI-052: storage full. A folder that cannot be written (its place taken
  // by a file) fails the same way, with a FileSystemException.
  group('when the files cannot be written (storage full)', () {
    late ArtworkCache blocked;

    setUp(() async {
      final taken = File('${temp.path}/blocked');
      await taken.writeAsString('not a folder');
      blocked = ArtworkCache(Directory(taken.path));
    });

    test('put returns false, throws nothing and leaves no part file', () async {
      expect(await blocked.put(album, picture('Ten')), isFalse);
      expect(await blocked.find(album, ArtworkSize.small), isNull);
    });

    test('copy returns false and throws nothing', () async {
      final other = MediaId.mediaStore(31);
      expect(await cache.put(album, picture('Ten')), isTrue);
      // A folder where the copy must go: the rename over it fails.
      final target = File('${temp.path}/artwork/small/ms_31');
      await Directory('${target.path}/x').create(recursive: true);
      expect(await cache.copy(album, other), isFalse);
      expect(File('${target.path}.part').existsSync(), isFalse);
    });

    test('a writable cache still answers true', () async {
      expect(await cache.put(album, picture('Ten')), isTrue);
    });
  });
}
