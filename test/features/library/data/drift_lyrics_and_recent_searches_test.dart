// Lyrics cache and recent searches CRUD (AC1) on an in-memory database.
// Fictional lyrics.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_lyrics_cache_repository.dart';
import 'package:offbeat_music/features/library/data/drift_recent_search_repository.dart';
import 'package:offbeat_music/features/library/domain/lyrics_cache_entry.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/recent_search.dart';

import '../domain/fixtures.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  group('lyrics cache', () {
    late DriftLyricsCacheRepository repository;
    setUp(() => repository = DriftLyricsCacheRepository(db));

    final trackId = MediaId.mediaStore(101);
    final synced = LyricsCacheEntry(
      trackId: trackId,
      kind: LyricsKind.synced,
      text: '[00:12.30]Salt in the wiring\n[00:15.80]static on the line',
      trackModifiedAt: modified,
      cachedAt: DateTime.utc(2026, 11, 30, 20, 1, 2, 345),
    );

    test('create, then read', () async {
      await repository.save(synced);

      expect(await repository.forTrack(trackId), synced);
      expect(await repository.forTrack(MediaId.mediaStore(999)), isNull);
    });

    test('update replaces the entry, also with "no lyrics"', () async {
      await repository.save(synced);
      final none = LyricsCacheEntry(
        trackId: trackId,
        kind: LyricsKind.none,
        text: '',
        trackModifiedAt: DateTime.utc(2026, 12, 1),
        cachedAt: DateTime.utc(2026, 12, 1, 0, 0, 1),
      );

      await repository.save(none);

      expect(await repository.forTrack(trackId), none);
    });

    test('plain lyrics keep their line breaks and characters', () async {
      final plain = LyricsCacheEntry(
        trackId: trackId,
        kind: LyricsKind.plain,
        text: 'Première ligne\n\n“quoted” — ünïcödé ✓',
        trackModifiedAt: modified,
        cachedAt: modified,
      );
      await repository.save(plain);
      expect(await repository.forTrack(trackId), plain);
    });

    test('delete removes the entry and reports whether it existed', () async {
      await repository.save(synced);

      expect(await repository.delete(trackId), isTrue);
      expect(await repository.forTrack(trackId), isNull);
      expect(await repository.delete(trackId), isFalse);
    });
  });

  group('recent searches', () {
    late DriftRecentSearchRepository repository;
    setUp(() => repository = DriftRecentSearchRepository(db));

    final older = RecentSearch(
      query: 'low tide',
      searchedAt: DateTime.utc(2026, 11, 29, 10),
    );
    final newer = RecentSearch(
      query: 'Mira Solanke',
      searchedAt: DateTime.utc(2026, 11, 30, 21, 4, 9, 487),
    );

    test('create, then read newest first', () async {
      await repository.save(older);
      await repository.save(newer);

      expect(await repository.all(), [newer, older]);
    });

    test('searching again moves the query to the top', () async {
      await repository.save(older);
      await repository.save(newer);
      final again = RecentSearch(
        query: 'low tide',
        searchedAt: DateTime.utc(2026, 12, 1),
      );

      await repository.save(again);

      expect(await repository.all(), [again, newer]);
    });

    test('queries differing in case are kept apart', () async {
      final upper = RecentSearch(
        query: 'LOW TIDE',
        searchedAt: older.searchedAt,
      );
      await repository.save(older);
      await repository.save(upper);
      expect(await repository.all(), hasLength(2));
    });

    test('delete removes one query and reports whether it existed', () async {
      await repository.save(older);
      await repository.save(newer);

      expect(await repository.delete('low tide'), isTrue);
      expect(await repository.all(), [newer]);
      expect(await repository.delete('low tide'), isFalse);
    });
  });
}
