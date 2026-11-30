// WI-025: play counts per track, watched, on an in-memory database.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/history/data/history_providers.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  final song = MediaId.mediaStore(7);
  final other = MediaId.mediaStore(8);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });
  tearDown(() => db.close());

  test('playCountProvider counts the plays of one track and updates', () async {
    final counts = <int>[];
    container.listen(playCountProvider(song), (_, next) {
      if (next.hasValue) counts.add(next.value!);
    }, fireImmediately: true);
    await pumpEventQueue();
    final history = container.read(playEventRepositoryProvider);
    final at = DateTime.utc(2026, 12, 1, 9);
    await history.record(
      trackId: song,
      playedAt: at,
      listened: const Duration(seconds: 30),
    );
    await pumpEventQueue();
    await history.record(
      trackId: other,
      playedAt: at,
      listened: const Duration(seconds: 30),
    );
    await pumpEventQueue();
    final second = await history.record(
      trackId: song,
      playedAt: at.add(const Duration(minutes: 4)),
      listened: const Duration(minutes: 3),
    );
    await pumpEventQueue();
    await history.delete(second.id);
    await pumpEventQueue();

    expect(counts, [0, 1, 2, 1]);
  });
}
