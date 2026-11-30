// Likes CRUD (AC1) on an in-memory database.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/domain/like.dart';

void main() {
  late AppDatabase db;
  late DriftLikeRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftLikeRepository(db);
  });

  tearDown(() => db.close());

  final first = Like(
    trackId: MediaId.mediaStore(101),
    likedAt: DateTime.utc(2026, 11, 29, 8, 0, 0, 125),
  );
  final second = Like(
    trackId: MediaId.mediaStore(102),
    likedAt: DateTime.utc(2026, 11, 30, 9),
  );

  test('create, then read one and all, newest first', () async {
    await repository.save(first);
    await repository.save(second);

    expect(await repository.forTrack(first.trackId), first);
    expect(await repository.forTrack(MediaId.mediaStore(999)), isNull);
    expect(await repository.all(), [second, first]);
  });

  test('times are stored in UTC with whole milliseconds', () async {
    final local = DateTime(2026, 11, 30, 21, 4, 9, 487, 999);
    await repository.save(Like(trackId: first.trackId, likedAt: local));

    final read = await repository.forTrack(first.trackId);
    expect(read!.likedAt, DateTime(2026, 11, 30, 21, 4, 9, 487).toUtc());
    expect(read.likedAt.isUtc, isTrue);
  });

  test('liking again updates the time', () async {
    await repository.save(first);
    await repository.save(second);
    final again = Like(
      trackId: first.trackId,
      likedAt: DateTime.utc(2026, 12, 1),
    );

    await repository.save(again);

    expect(await repository.forTrack(first.trackId), again);
    expect(await repository.all(), [again, second]);
  });

  test('delete removes the like and reports whether it existed', () async {
    await repository.save(first);

    expect(await repository.delete(first.trackId), isTrue);
    expect(await repository.forTrack(first.trackId), isNull);
    expect(await repository.delete(first.trackId), isFalse);
  });
}
