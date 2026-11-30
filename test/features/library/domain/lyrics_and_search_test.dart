// LyricsCacheEntry and RecentSearch.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/lyrics_cache_entry.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/recent_search.dart';

import '../../value_equality.dart';
import 'fixtures.dart';

void main() {
  final cached = DateTime.utc(2026, 5, 3);

  group('LyricsCacheEntry', () {
    LyricsCacheEntry entry({
      int trackId = 101,
      LyricsKind kind = LyricsKind.synced,
      String text = '[00:12.00]Salt in the wiring',
      DateTime? trackModifiedAt,
      DateTime? cachedAt,
    }) => LyricsCacheEntry(
      trackId: MediaId.mediaStore(trackId),
      kind: kind,
      text: text,
      trackModifiedAt: trackModifiedAt ?? modified,
      cachedAt: cachedAt ?? cached,
    );

    test('value equality covers every field', () {
      expectValueEquality(entry(), entry(), {
        'trackId': entry(trackId: 102),
        'kind': entry(kind: LyricsKind.plain),
        'text': entry(text: '[00:13.00]Other line'),
        'trackModifiedAt': entry(trackModifiedAt: added),
        'cachedAt': entry(cachedAt: DateTime.utc(2026, 5, 4)),
      });
    });

    test('"no lyrics" is cached with empty text', () {
      final none = entry(kind: LyricsKind.none, text: '');
      expect(none.kind, LyricsKind.none);
      expect(none.text, isEmpty);
    });

    test('is stale once the file changed or for another track', () {
      final track = sampleTrack();
      expect(entry().isStaleFor(track), isFalse);
      expect(entry().isStaleFor(track.copyWith(dateModified: cached)), isTrue);
      expect(entry(trackId: 102).isStaleFor(track), isTrue);
    });
  });

  group('RecentSearch', () {
    test('value equality covers every field', () {
      expectValueEquality(
        RecentSearch(query: 'low tide', searchedAt: cached),
        RecentSearch(query: 'low tide', searchedAt: cached),
        {
          'query': RecentSearch(query: 'rain', searchedAt: cached),
          'searchedAt': RecentSearch(
            query: 'low tide',
            searchedAt: DateTime.utc(2026, 5, 4),
          ),
        },
      );
    });
  });
}
