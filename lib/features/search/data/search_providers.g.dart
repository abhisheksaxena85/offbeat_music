// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(librarySearch)
final librarySearchProvider = LibrarySearchProvider._();

final class LibrarySearchProvider
    extends $FunctionalProvider<LibrarySearch, LibrarySearch, LibrarySearch>
    with $Provider<LibrarySearch> {
  LibrarySearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'librarySearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$librarySearchHash();

  @$internal
  @override
  $ProviderElement<LibrarySearch> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LibrarySearch create(Ref ref) {
    return librarySearch(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibrarySearch value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibrarySearch>(value),
    );
  }
}

String _$librarySearchHash() => r'0d6b43d9fed9aa13a7552b086a42c0736fbe8955';

/// The results for [query] as typed. Each query is read once; the screen
/// asks again as the person types.

@ProviderFor(searchResults)
final searchResultsProvider = SearchResultsFamily._();

/// The results for [query] as typed. Each query is read once; the screen
/// asks again as the person types.

final class SearchResultsProvider
    extends
        $FunctionalProvider<
          AsyncValue<SearchResults>,
          SearchResults,
          FutureOr<SearchResults>
        >
    with $FutureModifier<SearchResults>, $FutureProvider<SearchResults> {
  /// The results for [query] as typed. Each query is read once; the screen
  /// asks again as the person types.
  SearchResultsProvider._({
    required SearchResultsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'searchResultsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchResultsHash();

  @override
  String toString() {
    return r'searchResultsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SearchResults> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SearchResults> create(Ref ref) {
    final argument = this.argument as String;
    return searchResults(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SearchResultsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchResultsHash() => r'ed7376970d6f6393c50055c70e08e032b0c1e974';

/// The results for [query] as typed. Each query is read once; the screen
/// asks again as the person types.

final class SearchResultsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<SearchResults>, String> {
  SearchResultsFamily._()
    : super(
        retry: null,
        name: r'searchResultsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The results for [query] as typed. Each query is read once; the screen
  /// asks again as the person types.

  SearchResultsProvider call(String query) =>
      SearchResultsProvider._(argument: query, from: this);

  @override
  String toString() => r'searchResultsProvider';
}

/// "Recent searches" (S-11): record, remove one, clear.

@ProviderFor(recentSearches)
final recentSearchesProvider = RecentSearchesProvider._();

/// "Recent searches" (S-11): record, remove one, clear.

final class RecentSearchesProvider
    extends $FunctionalProvider<RecentSearches, RecentSearches, RecentSearches>
    with $Provider<RecentSearches> {
  /// "Recent searches" (S-11): record, remove one, clear.
  RecentSearchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentSearchesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentSearchesHash();

  @$internal
  @override
  $ProviderElement<RecentSearches> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RecentSearches create(Ref ref) {
    return recentSearches(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecentSearches value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecentSearches>(value),
    );
  }
}

String _$recentSearchesHash() => r'8ce3017a84e5d4407a462774c71db85e3cba86ed';

/// The recent searches shown on the Search screen, newest first, at most
/// ten.

@ProviderFor(recentSearchList)
final recentSearchListProvider = RecentSearchListProvider._();

/// The recent searches shown on the Search screen, newest first, at most
/// ten.

final class RecentSearchListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecentSearch>>,
          List<RecentSearch>,
          Stream<List<RecentSearch>>
        >
    with
        $FutureModifier<List<RecentSearch>>,
        $StreamProvider<List<RecentSearch>> {
  /// The recent searches shown on the Search screen, newest first, at most
  /// ten.
  RecentSearchListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentSearchListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentSearchListHash();

  @$internal
  @override
  $StreamProviderElement<List<RecentSearch>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<RecentSearch>> create(Ref ref) {
    return recentSearchList(ref);
  }
}

String _$recentSearchListHash() => r'20b49cb5ac5d2c3b818943949a18e72126130043';
