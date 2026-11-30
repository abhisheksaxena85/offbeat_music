// WI-025: likes and the "Liked songs" playlist (watched), on an in-memory
// database with fictional tracks.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/playlists/domain/like.dart';

import '../../library/domain/fixtures.dart';

Track track(int n) => sampleTrack().copyWith(
  id: MediaId.mediaStore(n),
  uri: 'content://media/external/audio/media/$n',
  title: 'Song $n',
);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  var now = DateTime.utc(2026, 12, 1, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    for (var n = 1; n <= 3; n++) {
      await DriftTrackRepository(db).save(track(n));
    }
    now = DateTime.utc(2026, 12, 1, 9);
    container = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        likeControlsProvider.overrideWith(
          (ref) =>
              LikeControls(ref.watch(likeRepositoryProvider), clock: () => now),
        ),
      ],
    );
  });
  tearDown(() => db.close());

  /// Every value [provider] gives from now on.
  List<T> watch<T>(ProviderListenable<AsyncValue<T>> provider) {
    final values = <T>[];
    container.listen(provider, (_, next) {
      if (next.hasValue) values.add(next.value as T);
    }, fireImmediately: true);
    return values;
  }

  Future<void> later() async {
    now = now.add(const Duration(minutes: 1));
    await pumpEventQueue();
  }

  test('the heart: isLikedProvider follows like, unlike and toggle', () async {
    final liked = watch(isLikedProvider(MediaId.mediaStore(1)));
    final controls = container.read(likeControlsProvider);
    await pumpEventQueue();

    await controls.like(MediaId.mediaStore(1));
    await later();
    expect(await controls.toggle(MediaId.mediaStore(1)), isFalse);
    await later();
    expect(await controls.toggle(MediaId.mediaStore(1)), isTrue);
    await later();

    expect(liked, [false, true, false, true]);
  });

  test('Liked songs: liked tracks, newest like first, updating', () async {
    final lists = watch(likedSongsProvider);
    final controls = container.read(likeControlsProvider);
    await pumpEventQueue();

    await controls.like(MediaId.mediaStore(2));
    await later();
    await controls.like(MediaId.mediaStore(3));
    await later();
    await controls.like(MediaId.mediaStore(1));
    await later();
    await controls.unlike(MediaId.mediaStore(3));
    await later();

    expect(
      [
        for (final list in lists) [for (final t in list) t.title],
      ],
      [
        <String>[],
        ['Song 2'],
        ['Song 3', 'Song 2'],
        ['Song 1', 'Song 3', 'Song 2'],
        ['Song 1', 'Song 2'],
      ],
    );
  });

  test(
    'a liked track gone from the library is left out, its like kept',
    () async {
      final controls = container.read(likeControlsProvider);
      await controls.like(MediaId.mediaStore(1));
      await later();
      await controls.like(MediaId.mediaStore(2));
      await DriftTrackRepository(db).delete(MediaId.mediaStore(2));

      container.listen(likedSongsProvider, (_, _) {});
      final songs = await container.read(likedSongsProvider.future);
      expect([for (final t in songs) t.title], ['Song 1']);
      expect(await DriftLikeRepository(db).all(), hasLength(2));
    },
  );

  test('watchAll and watchIsLiked on the repository', () async {
    final likes = DriftLikeRepository(db);
    final at = DateTime.utc(2026, 12, 1, 9);
    final seen = <List<int>>[];
    final subscription = likes.watchAll().listen(
      (l) => seen.add([for (final like in l) int.parse(like.trackId.sourceId)]),
    );
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    await likes.save(Like(trackId: MediaId.mediaStore(4), likedAt: at));
    await pumpEventQueue();
    await likes.save(
      Like(
        trackId: MediaId.mediaStore(5),
        likedAt: at.add(const Duration(seconds: 1)),
      ),
    );
    await pumpEventQueue();
    expect(seen, [
      <int>[],
      [4],
      [5, 4],
    ]);
    expect(await likes.watchIsLiked(MediaId.mediaStore(5)).first, isTrue);
    expect(await likes.watchIsLiked(MediaId.mediaStore(6)).first, isFalse);
  });
}
