// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_screen_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(searchClock)
final searchClockProvider = SearchClockProvider._();

final class SearchClockProvider
    extends $FunctionalProvider<SearchClock, SearchClock, SearchClock>
    with $Provider<SearchClock> {
  SearchClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchClockHash();

  @$internal
  @override
  $ProviderElement<SearchClock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SearchClock create(Ref ref) {
    return searchClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchClock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchClock>(value),
    );
  }
}

String _$searchClockHash() => r'b726e704d73d790c3b2bee2a54d8e01e20e22ed2';

/// "Did you mean" suggestions from the library (S-73).

@ProviderFor(searchSuggester)
final searchSuggesterProvider = SearchSuggesterProvider._();

/// "Did you mean" suggestions from the library (S-73).

final class SearchSuggesterProvider
    extends
        $FunctionalProvider<SearchSuggester, SearchSuggester, SearchSuggester>
    with $Provider<SearchSuggester> {
  /// "Did you mean" suggestions from the library (S-73).
  SearchSuggesterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchSuggesterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchSuggesterHash();

  @$internal
  @override
  $ProviderElement<SearchSuggester> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SearchSuggester create(Ref ref) {
    return searchSuggester(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchSuggester value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchSuggester>(value),
    );
  }
}

String _$searchSuggesterHash() => r'934b5fd4683a1650c895a8859f2d33488c007b56';

/// Typing, clearing and recent searches on the Search screen.
///
/// - Text with words is searched [debounce] after the last change; a
///   result that arrives after a newer change is dropped. Changes that do
///   not change the words (case, accents, spacing, punctuation) search
///   nothing new.
/// - No words: the browse state at once.
/// - Nothing found: "Did you mean" suggestions ([SearchSuggester]).
/// - A search is recorded in "Recent searches" when the person submits it
///   ([submit]), opens one of its results ([rememberSearch]) or picks a
///   recent search ([searchRecent]); not on every keystroke.
/// - A browse tile shows its genre's music ([browseGenre]): the field
///   shows the genre's name, and changing the words searches as usual.
/// - Studio's filter chips ([setFilter]) narrow the results to one group
///   ([filterResults]); the chip stays while typing.
/// - Playing: a song row plays the songs as shown from that song
///   ([playSongs]); the top result's button plays the song, the album, the
///   artist or the playlist ([playTop]).

@ProviderFor(SearchScreenController)
final searchScreenControllerProvider = SearchScreenControllerProvider._();

/// Typing, clearing and recent searches on the Search screen.
///
/// - Text with words is searched [debounce] after the last change; a
///   result that arrives after a newer change is dropped. Changes that do
///   not change the words (case, accents, spacing, punctuation) search
///   nothing new.
/// - No words: the browse state at once.
/// - Nothing found: "Did you mean" suggestions ([SearchSuggester]).
/// - A search is recorded in "Recent searches" when the person submits it
///   ([submit]), opens one of its results ([rememberSearch]) or picks a
///   recent search ([searchRecent]); not on every keystroke.
/// - A browse tile shows its genre's music ([browseGenre]): the field
///   shows the genre's name, and changing the words searches as usual.
/// - Studio's filter chips ([setFilter]) narrow the results to one group
///   ([filterResults]); the chip stays while typing.
/// - Playing: a song row plays the songs as shown from that song
///   ([playSongs]); the top result's button plays the song, the album, the
///   artist or the playlist ([playTop]).
final class SearchScreenControllerProvider
    extends $NotifierProvider<SearchScreenController, SearchState> {
  /// Typing, clearing and recent searches on the Search screen.
  ///
  /// - Text with words is searched [debounce] after the last change; a
  ///   result that arrives after a newer change is dropped. Changes that do
  ///   not change the words (case, accents, spacing, punctuation) search
  ///   nothing new.
  /// - No words: the browse state at once.
  /// - Nothing found: "Did you mean" suggestions ([SearchSuggester]).
  /// - A search is recorded in "Recent searches" when the person submits it
  ///   ([submit]), opens one of its results ([rememberSearch]) or picks a
  ///   recent search ([searchRecent]); not on every keystroke.
  /// - A browse tile shows its genre's music ([browseGenre]): the field
  ///   shows the genre's name, and changing the words searches as usual.
  /// - Studio's filter chips ([setFilter]) narrow the results to one group
  ///   ([filterResults]); the chip stays while typing.
  /// - Playing: a song row plays the songs as shown from that song
  ///   ([playSongs]); the top result's button plays the song, the album, the
  ///   artist or the playlist ([playTop]).
  SearchScreenControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchScreenControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchScreenControllerHash();

  @$internal
  @override
  SearchScreenController create() => SearchScreenController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchState>(value),
    );
  }
}

String _$searchScreenControllerHash() =>
    r'be64419500eef7bdfd2b6b4cedb2121fa3b71788';

/// Typing, clearing and recent searches on the Search screen.
///
/// - Text with words is searched [debounce] after the last change; a
///   result that arrives after a newer change is dropped. Changes that do
///   not change the words (case, accents, spacing, punctuation) search
///   nothing new.
/// - No words: the browse state at once.
/// - Nothing found: "Did you mean" suggestions ([SearchSuggester]).
/// - A search is recorded in "Recent searches" when the person submits it
///   ([submit]), opens one of its results ([rememberSearch]) or picks a
///   recent search ([searchRecent]); not on every keystroke.
/// - A browse tile shows its genre's music ([browseGenre]): the field
///   shows the genre's name, and changing the words searches as usual.
/// - Studio's filter chips ([setFilter]) narrow the results to one group
///   ([filterResults]); the chip stays while typing.
/// - Playing: a song row plays the songs as shown from that song
///   ([playSongs]); the top result's button plays the song, the album, the
///   artist or the playlist ([playTop]).

abstract class _$SearchScreenController extends $Notifier<SearchState> {
  SearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SearchState, SearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SearchState, SearchState>,
              SearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The browse tiles (S-11): [browseGenres] of the library, each with the
/// sleeve of its newest album. Follows the library while a scan fills it.

@ProviderFor(searchBrowseTiles)
final searchBrowseTilesProvider = SearchBrowseTilesProvider._();

/// The browse tiles (S-11): [browseGenres] of the library, each with the
/// sleeve of its newest album. Follows the library while a scan fills it.

final class SearchBrowseTilesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BrowseTile>>,
          List<BrowseTile>,
          FutureOr<List<BrowseTile>>
        >
    with $FutureModifier<List<BrowseTile>>, $FutureProvider<List<BrowseTile>> {
  /// The browse tiles (S-11): [browseGenres] of the library, each with the
  /// sleeve of its newest album. Follows the library while a scan fills it.
  SearchBrowseTilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchBrowseTilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchBrowseTilesHash();

  @$internal
  @override
  $FutureProviderElement<List<BrowseTile>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BrowseTile>> create(Ref ref) {
    return searchBrowseTiles(ref);
  }
}

String _$searchBrowseTilesHash() => r'47cac3b29125f6b9025a4849d57fa3d436451d99';
