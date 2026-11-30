// Search providers on the seeded library (WI-023, AC2), read as screens
// will read them.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/search/data/search_providers.dart';
import 'package:offbeat_music/features/search/domain/search_results.dart';

import '../../library/data/seeded_library.dart';
import '../search_samples.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await openSeededLibrary();
    await addSearchSamples(db);
    container = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() => db.close());

  Future<SearchResults> resultsFor(String query) async {
    final subscription = container.listen(
      searchResultsProvider(query),
      (_, _) {},
    );
    try {
      return await container.read(searchResultsProvider(query).future);
    } finally {
      subscription.close();
    }
  }

  test('searchResults gives the top result, groups and lyric lines', () async {
    final results = await resultsFor('low tide');

    expect((results.top! as AlbumHit).album.title, 'Low Tide Radio');
    expect(results.songs, hasLength(10));
    expect(results.lyrics.first.line.text, 'Low tide radio, play it slow');
  });

  test('each query has its own results', () async {
    expect((await resultsFor('mira')).top, isA<ArtistHit>());
    expect((await resultsFor('')).isEmpty, isTrue);
  });

  test('recent searches: record through the service, read the list', () async {
    final seen = <List<String>>[];
    final subscription = container.listen(recentSearchListProvider, (_, next) {
      if (next case AsyncData(:final value)) {
        seen.add([for (final s in value) s.query]);
      }
    }, fireImmediately: true);
    addTearDown(subscription.close);
    final recent = container.read(recentSearchesProvider);
    await recent.record('low tide', at: DateTime.utc(2026, 11, 30, 20));
    await recent.record('Mira', at: DateTime.utc(2026, 11, 30, 21));

    // The list follows the database stream; wait for it to catch up.
    for (var i = 0; i < 100 && (seen.isEmpty || seen.last.length < 2); i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(seen.last, ['Mira', 'low tide']);
  });
}
