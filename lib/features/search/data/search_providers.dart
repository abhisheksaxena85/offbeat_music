import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../library/data/library_providers.dart';
import '../../library/domain/recent_search.dart';
import '../domain/library_search.dart';
import '../domain/recent_searches.dart';
import '../domain/search_results.dart';

part 'search_providers.g.dart';

// Search (S-12; WI-023). The ranking lives in `LibrarySearch`; it reads the
// library through `searchIndexProvider`, so tests override the database
// (or the index) only.

@Riverpod(keepAlive: true)
LibrarySearch librarySearch(Ref ref) =>
    LibrarySearch(ref.watch(searchIndexProvider));

/// The results for [query] as typed. Each query is read once; the screen
/// asks again as the person types.
@riverpod
Future<SearchResults> searchResults(Ref ref, String query) =>
    ref.watch(librarySearchProvider).search(query);

/// "Recent searches" (S-11): record, remove one, clear.
@Riverpod(keepAlive: true)
RecentSearches recentSearches(Ref ref) =>
    RecentSearches(ref.watch(recentSearchRepositoryProvider));

/// The recent searches shown on the Search screen, newest first, at most
/// ten.
@riverpod
Stream<List<RecentSearch>> recentSearchList(Ref ref) =>
    ref.watch(recentSearchesProvider).watch();
