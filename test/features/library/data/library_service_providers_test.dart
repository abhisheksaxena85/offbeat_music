// The two library services WI-025 added for the player: tracks by id and
// the album artwork cache, read through a ProviderContainer.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart'
    show ArtworkSize;
import 'package:offbeat_music/features/library/domain/media_id.dart';

import 'seeded_library.dart';

void main() {
  late AppDatabase db;

  setUp(() async => db = await openSeededLibrary());
  tearDown(() => db.close());

  test('trackRepositoryProvider reads tracks from the database', () async {
    final container = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    final repository = container.read(trackRepositoryProvider);
    final first = seedTracks.first;

    final track = await repository.byId(first.id);
    expect(track?.id, first.id);
    expect(track?.title, first.title);
    expect(await repository.byId(MediaId.mediaStore(999999)), isNull);
  });

  test('artworkCacheProvider can be overridden with a test folder', () async {
    final folder = await Directory.systemTemp.createTemp('offbeat_art');
    addTearDown(() => folder.delete(recursive: true));
    final container = ProviderContainer.test(
      overrides: [
        artworkCacheProvider.overrideWith((ref) async => ArtworkCache(folder)),
      ],
    );

    final cache = await container.read(artworkCacheProvider.future);
    expect(cache.root.path, folder.path);
    expect(await cache.find(MediaId.mediaStore(31), ArtworkSize.large), isNull);
  });

  test(
    'albumArtworkFinderProvider finds the large thumbnail of an album',
    () async {
      final folder = await Directory.systemTemp.createTemp('offbeat_art');
      addTearDown(() => folder.delete(recursive: true));
      final cache = ArtworkCache(folder);
      final album = MediaId.mediaStore(31);
      final large = cache.fileFor(album, ArtworkSize.large);
      await large.parent.create(recursive: true);
      await large.writeAsBytes([1, 2, 3]);
      final container = ProviderContainer.test(
        overrides: [artworkCacheProvider.overrideWith((ref) async => cache)],
      );

      final find = container.read(albumArtworkFinderProvider);
      expect((await find(album))?.path, large.path);
      expect(await find(MediaId.mediaStore(32)), isNull);
    },
  );
}
