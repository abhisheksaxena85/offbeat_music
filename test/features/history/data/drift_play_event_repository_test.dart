// Play history CRUD (AC1) on an in-memory database.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/history/data/drift_play_event_repository.dart';
import 'package:offbeat_music/features/history/domain/play_event.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

void main() {
  late AppDatabase db;
  late DriftPlayEventRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftPlayEventRepository(db);
  });

  tearDown(() => db.close());

  final morning = DateTime.utc(2026, 11, 30, 8, 15, 0, 250);
  final evening = DateTime.utc(2026, 11, 30, 21, 4, 9, 487);

  test('record returns the stored play with a new id', () async {
    final first = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: const Duration(minutes: 3, seconds: 42),
    );
    final second = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: evening,
      listened: const Duration(seconds: 30),
    );

    expect(first.id, isNot(second.id));
    expect(await repository.byId(first.id), first);
    expect(await repository.byId(second.id), second);
    expect(await repository.byId(999), isNull);
    expect(await repository.all(), [second, first]);
  });

  test('time and duration keep whole milliseconds, in UTC', () async {
    final played = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: DateTime(2026, 11, 30, 21, 4, 9, 487, 999),
      listened: const Duration(seconds: 31, microseconds: 1500),
    );

    final read = await repository.byId(played.id);
    expect(read, played);
    expect(read!.playedAt, DateTime(2026, 11, 30, 21, 4, 9, 487).toUtc());
    expect(read.playedAt.isUtc, isTrue);
    expect(read.listened, const Duration(seconds: 31, milliseconds: 1));
  });

  test('update saves every field of an existing play', () async {
    final played = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: const Duration(seconds: 30),
    );
    final updated = PlayEvent(
      id: played.id,
      trackId: MediaId.mediaStore(102),
      playedAt: evening,
      listened: const Duration(minutes: 2),
    );

    expect(await repository.update(updated), isTrue);
    expect(await repository.byId(played.id), updated);

    final missing = PlayEvent(
      id: 999,
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: Duration.zero,
    );
    expect(await repository.update(missing), isFalse);
    expect(await repository.all(), [updated]);
  });

  test('delete removes the play and reports whether it existed', () async {
    final played = await repository.record(
      trackId: MediaId.mediaStore(101),
      playedAt: morning,
      listened: const Duration(seconds: 30),
    );

    expect(await repository.delete(played.id), isTrue);
    expect(await repository.byId(played.id), isNull);
    expect(await repository.delete(played.id), isFalse);
  });
}
