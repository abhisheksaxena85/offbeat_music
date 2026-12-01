// WI-034 session 3: the shared Artist controller (S-22) on the seeded
// library of WI-023 (artist 1 "Mira Solanke": albums 0–2, 30 songs; 0/0
// played 5 times, 0/1 3 times): its songs, popular songs and albums, Play
// / Shuffle / a popular song with the artist as the source (WI-055),
// Follow (= pin) and "Fans also like".
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/data/drift_pin_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/artist_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/collection_player.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_controller.dart';

import '../../data/seeded_library.dart';

/// What the fake player was asked: (shuffle, ids, start, source).
typedef _Call = (bool?, List<MediaId>, int, PlaySource?);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late List<_Call> calls;

  setUp(() async {
    db = await openSeededLibrary();
    calls = [];
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        libraryNowProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 1, 10),
        ),
        collectionPlayerProvider.overrideWithValue(
          CollectionPlayer(
            playTracks:
                (tracks, {startIndex = 0, source = PlaySource.other}) async =>
                    calls.add((
                      null,
                      [for (final t in tracks) t.id],
                      startIndex,
                      source,
                    )),
            setShuffle: (enabled) async =>
                calls.add((enabled, const [], 0, null)),
            random: math.Random(3),
          ),
        ),
      ],
      retry: (_, _) => null,
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<T> loaded<T>(
    ProviderListenable<AsyncValue<T>> provider, {
    bool Function(T)? where,
  }) async {
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    for (var i = 0; i < 500; i++) {
      final value = container.read(provider);
      if (value is AsyncError<T>) {
        Error.throwWithStackTrace(value.error, value.stackTrace);
      }
      if (value is AsyncData<T> && (where == null || where(value.value))) {
        return value.value;
      }
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    fail('$provider did not load');
  }

  List<MediaId> ids(List<Track> tracks) => [for (final t in tracks) t.id];

  test('the artist with its songs in album order, popular songs by plays '
      'and albums newest first', () async {
    final content = (await loaded(artistControllerProvider(seedArtistId(1))))!;
    expect(content.artist.name, 'Mira Solanke');
    expect(content.artist.albumCount, 3);
    expect(content.tracks, hasLength(30));
    // By album (A to Z: Harbour Sessions first), then track number.
    expect(content.tracks.first.id, seedTrackId(2, 0));
    expect(content.tracks[10].id, seedTrackId(0, 0));
    expect(content.popular, hasLength(artistPopularLimit));
    expect(content.popular.take(2).map((t) => t.id), [
      seedTrackId(0, 0),
      seedTrackId(0, 1),
    ]);
    // 2012, 2011, 2010.
    expect(content.albums.map((a) => a.id), [
      seedAlbumId(2),
      seedAlbumId(1),
      seedAlbumId(0),
    ]);
  });

  test('an artist not in the library reads as null', () async {
    expect(
      await loaded(artistControllerProvider(MediaId.mediaStore(999))),
      isNull,
    );
  });

  test('Play: every song in order, shuffle off; Shuffle: shuffle on; a '
      'popular song: the popular songs from it; all as the artist', () async {
    final id = seedArtistId(1);
    final content = (await loaded(artistControllerProvider(id)))!;
    final controller = container.read(artistControllerProvider(id).notifier);
    final source = ArtistPlaySource(id);

    await controller.play();
    expect(calls.first.$1, isFalse);
    expect(calls.last.$2, ids(content.tracks));
    expect((calls.last.$3, calls.last.$4), (0, source));

    calls.clear();
    await controller.shuffle();
    expect(calls.first.$1, isTrue);
    expect(calls.last.$2, ids(content.tracks));
    expect(calls.last.$4, source);

    calls.clear();
    await controller.playPopular(content.popular[1]);
    expect(calls, hasLength(1));
    expect(calls.single.$2, ids(content.popular));
    expect((calls.single.$3, calls.single.$4), (1, source));
  });

  test('Follow pins the artist to the Library; again unpins it', () async {
    final id = seedArtistId(1);
    final controller = container.read(artistControllerProvider(id).notifier);
    final pins = DriftPinRepository(db);

    expect(await controller.toggleFollow(), isTrue);
    expect(await pins.isPinned(ArtistPin(id)).first, isTrue);
    expect(await controller.toggleFollow(), isFalse);
    expect(await pins.isPinned(ArtistPin(id)).first, isFalse);
  });

  test('"Fans also like": artists sharing the genres, the one sharing all '
      'three first, each with its newest album; never the artist', () async {
    // Mira Solanke: Indie, Jazz, Ambient (10 songs each). Élan Vital
    // (albums 12–14) has all three.
    final similar = await loaded(similarArtistsOfProvider(seedArtistId(1)));
    expect(similar, isNotEmpty);
    expect(similar.first.artist.name, 'Élan Vital');
    expect(similar.first.newestAlbumId, seedAlbumId(14));
    expect(similar.map((s) => s.artist.id), isNot(contains(seedArtistId(1))));
  });
}
