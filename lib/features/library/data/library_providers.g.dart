// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(libraryListings)
final libraryListingsProvider = LibraryListingsProvider._();

final class LibraryListingsProvider
    extends
        $FunctionalProvider<LibraryListings, LibraryListings, LibraryListings>
    with $Provider<LibraryListings> {
  LibraryListingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryListingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryListingsHash();

  @$internal
  @override
  $ProviderElement<LibraryListings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LibraryListings create(Ref ref) {
    return libraryListings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryListings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryListings>(value),
    );
  }
}

String _$libraryListingsHash() => r'dd7703d553931184d48be0b59d974ae018c5deeb';

@ProviderFor(collectionQueries)
final collectionQueriesProvider = CollectionQueriesProvider._();

final class CollectionQueriesProvider
    extends
        $FunctionalProvider<
          CollectionQueries,
          CollectionQueries,
          CollectionQueries
        >
    with $Provider<CollectionQueries> {
  CollectionQueriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'collectionQueriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$collectionQueriesHash();

  @$internal
  @override
  $ProviderElement<CollectionQueries> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CollectionQueries create(Ref ref) {
    return collectionQueries(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CollectionQueries value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CollectionQueries>(value),
    );
  }
}

String _$collectionQueriesHash() => r'eca98fe221421ebe55dab8a99dabfef632070546';

@ProviderFor(folderTree)
final folderTreeProvider = FolderTreeProvider._();

final class FolderTreeProvider
    extends $FunctionalProvider<FolderTree, FolderTree, FolderTree>
    with $Provider<FolderTree> {
  FolderTreeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderTreeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderTreeHash();

  @$internal
  @override
  $ProviderElement<FolderTree> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FolderTree create(Ref ref) {
    return folderTree(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FolderTree value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FolderTree>(value),
    );
  }
}

String _$folderTreeHash() => r'574b79e83d921556f25d012bd220fc7ec7ddb400';

@ProviderFor(pinRepository)
final pinRepositoryProvider = PinRepositoryProvider._();

final class PinRepositoryProvider
    extends $FunctionalProvider<PinRepository, PinRepository, PinRepository>
    with $Provider<PinRepository> {
  PinRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinRepositoryHash();

  @$internal
  @override
  $ProviderElement<PinRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PinRepository create(Ref ref) {
    return pinRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PinRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PinRepository>(value),
    );
  }
}

String _$pinRepositoryHash() => r'a540dbe6f87b5997d41fdaac51466fe880d72d2b';

/// Stored recent searches (used by `features/search`, which keeps the
/// order, dedupe and cap rules).

@ProviderFor(recentSearchRepository)
final recentSearchRepositoryProvider = RecentSearchRepositoryProvider._();

/// Stored recent searches (used by `features/search`, which keeps the
/// order, dedupe and cap rules).

final class RecentSearchRepositoryProvider
    extends
        $FunctionalProvider<
          RecentSearchRepository,
          RecentSearchRepository,
          RecentSearchRepository
        >
    with $Provider<RecentSearchRepository> {
  /// Stored recent searches (used by `features/search`, which keeps the
  /// order, dedupe and cap rules).
  RecentSearchRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentSearchRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentSearchRepositoryHash();

  @$internal
  @override
  $ProviderElement<RecentSearchRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RecentSearchRepository create(Ref ref) {
    return recentSearchRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecentSearchRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecentSearchRepository>(value),
    );
  }
}

String _$recentSearchRepositoryHash() =>
    r'739cd4afb52d68e53e2809fa1eb6c257bf36bb64';

/// What search reads from the library (used by `features/search`).

@ProviderFor(searchIndex)
final searchIndexProvider = SearchIndexProvider._();

/// What search reads from the library (used by `features/search`).

final class SearchIndexProvider
    extends $FunctionalProvider<SearchIndex, SearchIndex, SearchIndex>
    with $Provider<SearchIndex> {
  /// What search reads from the library (used by `features/search`).
  SearchIndexProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchIndexProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchIndexHash();

  @$internal
  @override
  $ProviderElement<SearchIndex> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SearchIndex create(Ref ref) {
    return searchIndex(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchIndex value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchIndex>(value),
    );
  }
}

String _$searchIndexHash() => r'384e1ecb0aebe6f2d41531fbf91ada8581dc6d3e';

/// Tracks by id, with tag overrides applied (used by `features/player` to
/// build queues and restore the last session, WI-025).

@ProviderFor(trackRepository)
final trackRepositoryProvider = TrackRepositoryProvider._();

/// Tracks by id, with tag overrides applied (used by `features/player` to
/// build queues and restore the last session, WI-025).

final class TrackRepositoryProvider
    extends
        $FunctionalProvider<TrackRepository, TrackRepository, TrackRepository>
    with $Provider<TrackRepository> {
  /// Tracks by id, with tag overrides applied (used by `features/player` to
  /// build queues and restore the last session, WI-025).
  TrackRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackRepositoryHash();

  @$internal
  @override
  $ProviderElement<TrackRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TrackRepository create(Ref ref) {
    return trackRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrackRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrackRepository>(value),
    );
  }
}

String _$trackRepositoryHash() => r'a731c229fef9f1828223729986b2462ab77e9ba8';

/// The album artwork thumbnails the scanner keeps (`<app support>/artwork`;
/// used by `features/player` for queue items and the accent, WI-025). Tests
/// override it with a cache in a temporary folder.

@ProviderFor(artworkCache)
final artworkCacheProvider = ArtworkCacheProvider._();

/// The album artwork thumbnails the scanner keeps (`<app support>/artwork`;
/// used by `features/player` for queue items and the accent, WI-025). Tests
/// override it with a cache in a temporary folder.

final class ArtworkCacheProvider
    extends
        $FunctionalProvider<
          AsyncValue<ArtworkCache>,
          ArtworkCache,
          FutureOr<ArtworkCache>
        >
    with $FutureModifier<ArtworkCache>, $FutureProvider<ArtworkCache> {
  /// The album artwork thumbnails the scanner keeps (`<app support>/artwork`;
  /// used by `features/player` for queue items and the accent, WI-025). Tests
  /// override it with a cache in a temporary folder.
  ArtworkCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'artworkCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$artworkCacheHash();

  @$internal
  @override
  $FutureProviderElement<ArtworkCache> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ArtworkCache> create(Ref ref) {
    return artworkCache(ref);
  }
}

String _$artworkCacheHash() => r'a9ca7c14659af1ed11591ed582b0ac01c5cd515e';

/// The album artwork queue items show (`OffbeatMediaItems.fromTrack`, used
/// by `features/player`, WI-025), from [artworkCacheProvider].

@ProviderFor(albumArtworkFinder)
final albumArtworkFinderProvider = AlbumArtworkFinderProvider._();

/// The album artwork queue items show (`OffbeatMediaItems.fromTrack`, used
/// by `features/player`, WI-025), from [artworkCacheProvider].

final class AlbumArtworkFinderProvider
    extends
        $FunctionalProvider<
          AlbumArtworkFinder,
          AlbumArtworkFinder,
          AlbumArtworkFinder
        >
    with $Provider<AlbumArtworkFinder> {
  /// The album artwork queue items show (`OffbeatMediaItems.fromTrack`, used
  /// by `features/player`, WI-025), from [artworkCacheProvider].
  AlbumArtworkFinderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'albumArtworkFinderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$albumArtworkFinderHash();

  @$internal
  @override
  $ProviderElement<AlbumArtworkFinder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AlbumArtworkFinder create(Ref ref) {
    return albumArtworkFinder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AlbumArtworkFinder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AlbumArtworkFinder>(value),
    );
  }
}

String _$albumArtworkFinderHash() =>
    r'adaf3c838d2978d4d6146ce68c23d4e56427a78e';

/// How many times a scan changed each album's artwork in this app run
/// (BUG-017), by album id (`MediaId.value`); albums not changed are absent.
/// Part of [AlbumArtworkImage]'s key, so a cover stored by a later scan
/// shows without a restart.

@ProviderFor(AlbumArtworkVersions)
final albumArtworkVersionsProvider = AlbumArtworkVersionsProvider._();

/// How many times a scan changed each album's artwork in this app run
/// (BUG-017), by album id (`MediaId.value`); albums not changed are absent.
/// Part of [AlbumArtworkImage]'s key, so a cover stored by a later scan
/// shows without a restart.
final class AlbumArtworkVersionsProvider
    extends $NotifierProvider<AlbumArtworkVersions, Map<String, int>> {
  /// How many times a scan changed each album's artwork in this app run
  /// (BUG-017), by album id (`MediaId.value`); albums not changed are absent.
  /// Part of [AlbumArtworkImage]'s key, so a cover stored by a later scan
  /// shows without a restart.
  AlbumArtworkVersionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'albumArtworkVersionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$albumArtworkVersionsHash();

  @$internal
  @override
  AlbumArtworkVersions create() => AlbumArtworkVersions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, int>>(value),
    );
  }
}

String _$albumArtworkVersionsHash() =>
    r'fbc41b8ceeb741462da8a5c675246f3eaeb27f07';

/// How many times a scan changed each album's artwork in this app run
/// (BUG-017), by album id (`MediaId.value`); albums not changed are absent.
/// Part of [AlbumArtworkImage]'s key, so a cover stored by a later scan
/// shows without a restart.

abstract class _$AlbumArtworkVersions extends $Notifier<Map<String, int>> {
  Map<String, int> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, int>, Map<String, int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, int>, Map<String, int>>,
              Map<String, int>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// [AlbumArtworkImages] from [artworkCacheProvider] and
/// [albumArtworkVersionsProvider]; null until the cache folder is known
/// (WI-030: Home's sleeves).

@ProviderFor(albumArtworkImages)
final albumArtworkImagesProvider = AlbumArtworkImagesProvider._();

/// [AlbumArtworkImages] from [artworkCacheProvider] and
/// [albumArtworkVersionsProvider]; null until the cache folder is known
/// (WI-030: Home's sleeves).

final class AlbumArtworkImagesProvider
    extends
        $FunctionalProvider<
          AlbumArtworkImages?,
          AlbumArtworkImages?,
          AlbumArtworkImages?
        >
    with $Provider<AlbumArtworkImages?> {
  /// [AlbumArtworkImages] from [artworkCacheProvider] and
  /// [albumArtworkVersionsProvider]; null until the cache folder is known
  /// (WI-030: Home's sleeves).
  AlbumArtworkImagesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'albumArtworkImagesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$albumArtworkImagesHash();

  @$internal
  @override
  $ProviderElement<AlbumArtworkImages?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AlbumArtworkImages? create(Ref ref) {
    return albumArtworkImages(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AlbumArtworkImages? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AlbumArtworkImages?>(value),
    );
  }
}

String _$albumArtworkImagesHash() =>
    r'a2030363d48a567e4fef90970e072bc181a3fe86';

@ProviderFor(libraryPlaylists)
final libraryPlaylistsProvider = LibraryPlaylistsFamily._();

final class LibraryPlaylistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlaylistSummary>>,
          List<PlaylistSummary>,
          Stream<List<PlaylistSummary>>
        >
    with
        $FutureModifier<List<PlaylistSummary>>,
        $StreamProvider<List<PlaylistSummary>> {
  LibraryPlaylistsProvider._({
    required LibraryPlaylistsFamily super.from,
    required LibrarySort super.argument,
  }) : super(
         retry: null,
         name: r'libraryPlaylistsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$libraryPlaylistsHash();

  @override
  String toString() {
    return r'libraryPlaylistsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<PlaylistSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PlaylistSummary>> create(Ref ref) {
    final argument = this.argument as LibrarySort;
    return libraryPlaylists(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LibraryPlaylistsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$libraryPlaylistsHash() => r'07b0b8d0677262dcc9ce82f3b4632a063d7a2111';

final class LibraryPlaylistsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<PlaylistSummary>>, LibrarySort> {
  LibraryPlaylistsFamily._()
    : super(
        retry: null,
        name: r'libraryPlaylistsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LibraryPlaylistsProvider call(LibrarySort sort) =>
      LibraryPlaylistsProvider._(argument: sort, from: this);

  @override
  String toString() => r'libraryPlaylistsProvider';
}

@ProviderFor(libraryAlbums)
final libraryAlbumsProvider = LibraryAlbumsFamily._();

final class LibraryAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Album>>,
          List<Album>,
          Stream<List<Album>>
        >
    with $FutureModifier<List<Album>>, $StreamProvider<List<Album>> {
  LibraryAlbumsProvider._({
    required LibraryAlbumsFamily super.from,
    required LibrarySort super.argument,
  }) : super(
         retry: null,
         name: r'libraryAlbumsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$libraryAlbumsHash();

  @override
  String toString() {
    return r'libraryAlbumsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Album>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Album>> create(Ref ref) {
    final argument = this.argument as LibrarySort;
    return libraryAlbums(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LibraryAlbumsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$libraryAlbumsHash() => r'23585175b3a072dd6f7aa0b31f5552a3af5401af';

final class LibraryAlbumsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Album>>, LibrarySort> {
  LibraryAlbumsFamily._()
    : super(
        retry: null,
        name: r'libraryAlbumsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LibraryAlbumsProvider call(LibrarySort sort) =>
      LibraryAlbumsProvider._(argument: sort, from: this);

  @override
  String toString() => r'libraryAlbumsProvider';
}

@ProviderFor(libraryArtists)
final libraryArtistsProvider = LibraryArtistsFamily._();

final class LibraryArtistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Artist>>,
          List<Artist>,
          Stream<List<Artist>>
        >
    with $FutureModifier<List<Artist>>, $StreamProvider<List<Artist>> {
  LibraryArtistsProvider._({
    required LibraryArtistsFamily super.from,
    required LibrarySort super.argument,
  }) : super(
         retry: null,
         name: r'libraryArtistsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$libraryArtistsHash();

  @override
  String toString() {
    return r'libraryArtistsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Artist>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Artist>> create(Ref ref) {
    final argument = this.argument as LibrarySort;
    return libraryArtists(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LibraryArtistsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$libraryArtistsHash() => r'dc572b3c067edfdb27ac2dd94e62e425fe6bbddc';

final class LibraryArtistsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Artist>>, LibrarySort> {
  LibraryArtistsFamily._()
    : super(
        retry: null,
        name: r'libraryArtistsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LibraryArtistsProvider call(LibrarySort sort) =>
      LibraryArtistsProvider._(argument: sort, from: this);

  @override
  String toString() => r'libraryArtistsProvider';
}

@ProviderFor(librarySongs)
final librarySongsProvider = LibrarySongsFamily._();

final class LibrarySongsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  LibrarySongsProvider._({
    required LibrarySongsFamily super.from,
    required LibrarySort super.argument,
  }) : super(
         retry: null,
         name: r'librarySongsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$librarySongsHash();

  @override
  String toString() {
    return r'librarySongsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as LibrarySort;
    return librarySongs(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LibrarySongsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$librarySongsHash() => r'2dc668b61dfae780ccc6d70f8d4fe5991227c7a6';

final class LibrarySongsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Track>>, LibrarySort> {
  LibrarySongsFamily._()
    : super(
        retry: null,
        name: r'librarySongsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LibrarySongsProvider call(LibrarySort sort) =>
      LibrarySongsProvider._(argument: sort, from: this);

  @override
  String toString() => r'librarySongsProvider';
}

@ProviderFor(libraryGenres)
final libraryGenresProvider = LibraryGenresProvider._();

final class LibraryGenresProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Genre>>,
          List<Genre>,
          Stream<List<Genre>>
        >
    with $FutureModifier<List<Genre>>, $StreamProvider<List<Genre>> {
  LibraryGenresProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryGenresProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryGenresHash();

  @$internal
  @override
  $StreamProviderElement<List<Genre>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Genre>> create(Ref ref) {
    return libraryGenres(ref);
  }
}

String _$libraryGenresHash() => r'3c49eee01553f5628875a88edf165fbd4f13eaef';

/// Home "Recently added" (S-10).

@ProviderFor(recentlyAdded)
final recentlyAddedProvider = RecentlyAddedFamily._();

/// Home "Recently added" (S-10).

final class RecentlyAddedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  /// Home "Recently added" (S-10).
  RecentlyAddedProvider._({
    required RecentlyAddedFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'recentlyAddedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recentlyAddedHash();

  @override
  String toString() {
    return r'recentlyAddedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as int;
    return recentlyAdded(ref, limit: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecentlyAddedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recentlyAddedHash() => r'9774ce64ad9d2eeddacaef97fabead1d268485ce';

/// Home "Recently added" (S-10).

final class RecentlyAddedFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Track>>, int> {
  RecentlyAddedFamily._()
    : super(
        retry: null,
        name: r'recentlyAddedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Home "Recently added" (S-10).

  RecentlyAddedProvider call({int limit = 20}) =>
      RecentlyAddedProvider._(argument: limit, from: this);

  @override
  String toString() => r'recentlyAddedProvider';
}

/// Home's "Recently added" shelf (S-10, WI-030): the newest albums.

@ProviderFor(recentlyAddedAlbums)
final recentlyAddedAlbumsProvider = RecentlyAddedAlbumsFamily._();

/// Home's "Recently added" shelf (S-10, WI-030): the newest albums.

final class RecentlyAddedAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Album>>,
          List<Album>,
          Stream<List<Album>>
        >
    with $FutureModifier<List<Album>>, $StreamProvider<List<Album>> {
  /// Home's "Recently added" shelf (S-10, WI-030): the newest albums.
  RecentlyAddedAlbumsProvider._({
    required RecentlyAddedAlbumsFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'recentlyAddedAlbumsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recentlyAddedAlbumsHash();

  @override
  String toString() {
    return r'recentlyAddedAlbumsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Album>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Album>> create(Ref ref) {
    final argument = this.argument as int;
    return recentlyAddedAlbums(ref, limit: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecentlyAddedAlbumsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recentlyAddedAlbumsHash() =>
    r'f9e879e88697e786fff120988317a03abf836e1e';

/// Home's "Recently added" shelf (S-10, WI-030): the newest albums.

final class RecentlyAddedAlbumsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Album>>, int> {
  RecentlyAddedAlbumsFamily._()
    : super(
        retry: null,
        name: r'recentlyAddedAlbumsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Home's "Recently added" shelf (S-10, WI-030): the newest albums.

  RecentlyAddedAlbumsProvider call({int limit = 10}) =>
      RecentlyAddedAlbumsProvider._(argument: limit, from: this);

  @override
  String toString() => r'recentlyAddedAlbumsProvider';
}

/// Home "Recently played" (S-10, WI-030): the tracks played last.

@ProviderFor(recentlyPlayed)
final recentlyPlayedProvider = RecentlyPlayedFamily._();

/// Home "Recently played" (S-10, WI-030): the tracks played last.

final class RecentlyPlayedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  /// Home "Recently played" (S-10, WI-030): the tracks played last.
  RecentlyPlayedProvider._({
    required RecentlyPlayedFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'recentlyPlayedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recentlyPlayedHash();

  @override
  String toString() {
    return r'recentlyPlayedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as int;
    return recentlyPlayed(ref, limit: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecentlyPlayedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recentlyPlayedHash() => r'770ef4d71ba43eae269dc2e08ea517083cf33f6b';

/// Home "Recently played" (S-10, WI-030): the tracks played last.

final class RecentlyPlayedFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Track>>, int> {
  RecentlyPlayedFamily._()
    : super(
        retry: null,
        name: r'recentlyPlayedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Home "Recently played" (S-10, WI-030): the tracks played last.

  RecentlyPlayedProvider call({int limit = 20}) =>
      RecentlyPlayedProvider._(argument: limit, from: this);

  @override
  String toString() => r'recentlyPlayedProvider';
}

/// Home "Jump back in" (S-10, WI-055): the albums, artists, playlists and
/// Liked songs plays were started from last.
/// History (S-26, WI-045): the newest plays, each with its track.

@ProviderFor(playHistory)
final playHistoryProvider = PlayHistoryFamily._();

/// Home "Jump back in" (S-10, WI-055): the albums, artists, playlists and
/// Liked songs plays were started from last.
/// History (S-26, WI-045): the newest plays, each with its track.

final class PlayHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlayedTrack>>,
          List<PlayedTrack>,
          Stream<List<PlayedTrack>>
        >
    with
        $FutureModifier<List<PlayedTrack>>,
        $StreamProvider<List<PlayedTrack>> {
  /// Home "Jump back in" (S-10, WI-055): the albums, artists, playlists and
  /// Liked songs plays were started from last.
  /// History (S-26, WI-045): the newest plays, each with its track.
  PlayHistoryProvider._({
    required PlayHistoryFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'playHistoryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$playHistoryHash();

  @override
  String toString() {
    return r'playHistoryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<PlayedTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PlayedTrack>> create(Ref ref) {
    final argument = this.argument as int;
    return playHistory(ref, limit: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PlayHistoryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$playHistoryHash() => r'40e7a27fd334eb54c58df3452b80f3b573ef7637';

/// Home "Jump back in" (S-10, WI-055): the albums, artists, playlists and
/// Liked songs plays were started from last.
/// History (S-26, WI-045): the newest plays, each with its track.

final class PlayHistoryFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<PlayedTrack>>, int> {
  PlayHistoryFamily._()
    : super(
        retry: null,
        name: r'playHistoryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Home "Jump back in" (S-10, WI-055): the albums, artists, playlists and
  /// Liked songs plays were started from last.
  /// History (S-26, WI-045): the newest plays, each with its track.

  PlayHistoryProvider call({int limit = 500}) =>
      PlayHistoryProvider._(argument: limit, from: this);

  @override
  String toString() => r'playHistoryProvider';
}

@ProviderFor(recentSources)
final recentSourcesProvider = RecentSourcesFamily._();

final class RecentSourcesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecentSource>>,
          List<RecentSource>,
          Stream<List<RecentSource>>
        >
    with
        $FutureModifier<List<RecentSource>>,
        $StreamProvider<List<RecentSource>> {
  RecentSourcesProvider._({
    required RecentSourcesFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'recentSourcesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recentSourcesHash();

  @override
  String toString() {
    return r'recentSourcesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<RecentSource>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<RecentSource>> create(Ref ref) {
    final argument = this.argument as int;
    return recentSources(ref, limit: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecentSourcesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recentSourcesHash() => r'51ba19a255a04d7e674568e53d860a4484b685e4';

final class RecentSourcesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<RecentSource>>, int> {
  RecentSourcesFamily._()
    : super(
        retry: null,
        name: r'recentSourcesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RecentSourcesProvider call({int limit = 10}) =>
      RecentSourcesProvider._(argument: limit, from: this);

  @override
  String toString() => r'recentSourcesProvider';
}

/// Home "Jump back in" (S-10, WI-030): the albums played last, by plays
/// with no source (WI-055).

@ProviderFor(recentlyPlayedAlbums)
final recentlyPlayedAlbumsProvider = RecentlyPlayedAlbumsFamily._();

/// Home "Jump back in" (S-10, WI-030): the albums played last, by plays
/// with no source (WI-055).

final class RecentlyPlayedAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlayedAlbum>>,
          List<PlayedAlbum>,
          Stream<List<PlayedAlbum>>
        >
    with
        $FutureModifier<List<PlayedAlbum>>,
        $StreamProvider<List<PlayedAlbum>> {
  /// Home "Jump back in" (S-10, WI-030): the albums played last, by plays
  /// with no source (WI-055).
  RecentlyPlayedAlbumsProvider._({
    required RecentlyPlayedAlbumsFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'recentlyPlayedAlbumsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recentlyPlayedAlbumsHash();

  @override
  String toString() {
    return r'recentlyPlayedAlbumsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<PlayedAlbum>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PlayedAlbum>> create(Ref ref) {
    final argument = this.argument as int;
    return recentlyPlayedAlbums(ref, limit: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecentlyPlayedAlbumsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recentlyPlayedAlbumsHash() =>
    r'749b72175ba5d7b80d9d9348c6d8c5b6fa7e2cf6';

/// Home "Jump back in" (S-10, WI-030): the albums played last, by plays
/// with no source (WI-055).

final class RecentlyPlayedAlbumsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<PlayedAlbum>>, int> {
  RecentlyPlayedAlbumsFamily._()
    : super(
        retry: null,
        name: r'recentlyPlayedAlbumsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Home "Jump back in" (S-10, WI-030): the albums played last, by plays
  /// with no source (WI-055).

  RecentlyPlayedAlbumsProvider call({int limit = 10}) =>
      RecentlyPlayedAlbumsProvider._(argument: limit, from: this);

  @override
  String toString() => r'recentlyPlayedAlbumsProvider';
}

/// Home "Jump back in" (S-10, WI-030): when a liked song was last played,
/// by plays with no source (WI-055).

@ProviderFor(likedSongsLastPlayed)
final likedSongsLastPlayedProvider = LikedSongsLastPlayedProvider._();

/// Home "Jump back in" (S-10, WI-030): when a liked song was last played,
/// by plays with no source (WI-055).

final class LikedSongsLastPlayedProvider
    extends
        $FunctionalProvider<AsyncValue<DateTime?>, DateTime?, Stream<DateTime?>>
    with $FutureModifier<DateTime?>, $StreamProvider<DateTime?> {
  /// Home "Jump back in" (S-10, WI-030): when a liked song was last played,
  /// by plays with no source (WI-055).
  LikedSongsLastPlayedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'likedSongsLastPlayedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$likedSongsLastPlayedHash();

  @$internal
  @override
  $StreamProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<DateTime?> create(Ref ref) {
    return likedSongsLastPlayed(ref);
  }
}

String _$likedSongsLastPlayedHash() =>
    r'8cfd6415e311ef595648a73c9ed2c02b2dfeddb8';

/// Studio Home's daily mixes (S-10, WI-031): every track with its plays
/// before [before] (the start of the day).

@ProviderFor(trackPlays)
final trackPlaysProvider = TrackPlaysFamily._();

/// Studio Home's daily mixes (S-10, WI-031): every track with its plays
/// before [before] (the start of the day).

final class TrackPlaysProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TrackPlays>>,
          List<TrackPlays>,
          Stream<List<TrackPlays>>
        >
    with $FutureModifier<List<TrackPlays>>, $StreamProvider<List<TrackPlays>> {
  /// Studio Home's daily mixes (S-10, WI-031): every track with its plays
  /// before [before] (the start of the day).
  TrackPlaysProvider._({
    required TrackPlaysFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'trackPlaysProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackPlaysHash();

  @override
  String toString() {
    return r'trackPlaysProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<TrackPlays>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TrackPlays>> create(Ref ref) {
    final argument = this.argument as DateTime;
    return trackPlays(ref, before: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TrackPlaysProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackPlaysHash() => r'44849ea4e691de232d3d200674476f41862063cd';

/// Studio Home's daily mixes (S-10, WI-031): every track with its plays
/// before [before] (the start of the day).

final class TrackPlaysFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<TrackPlays>>, DateTime> {
  TrackPlaysFamily._()
    : super(
        retry: null,
        name: r'trackPlaysProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Studio Home's daily mixes (S-10, WI-031): every track with its plays
  /// before [before] (the start of the day).

  TrackPlaysProvider call({required DateTime before}) =>
      TrackPlaysProvider._(argument: before, from: this);

  @override
  String toString() => r'trackPlaysProvider';
}

/// Studio Home's stats teaser (S-10, WI-031): listening from [since] on.

@ProviderFor(listeningSince)
final listeningSinceProvider = ListeningSinceFamily._();

/// Studio Home's stats teaser (S-10, WI-031): listening from [since] on.

final class ListeningSinceProvider
    extends
        $FunctionalProvider<
          AsyncValue<ListeningSummary>,
          ListeningSummary,
          Stream<ListeningSummary>
        >
    with $FutureModifier<ListeningSummary>, $StreamProvider<ListeningSummary> {
  /// Studio Home's stats teaser (S-10, WI-031): listening from [since] on.
  ListeningSinceProvider._({
    required ListeningSinceFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'listeningSinceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$listeningSinceHash();

  @override
  String toString() {
    return r'listeningSinceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<ListeningSummary> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ListeningSummary> create(Ref ref) {
    final argument = this.argument as DateTime;
    return listeningSince(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ListeningSinceProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$listeningSinceHash() => r'0e8edb78608fdb79e642d53aa213d8a8777bf437';

/// Studio Home's stats teaser (S-10, WI-031): listening from [since] on.

final class ListeningSinceFamily extends $Family
    with $FunctionalFamilyOverride<Stream<ListeningSummary>, DateTime> {
  ListeningSinceFamily._()
    : super(
        retry: null,
        name: r'listeningSinceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Studio Home's stats teaser (S-10, WI-031): listening from [since] on.

  ListeningSinceProvider call(DateTime since) =>
      ListeningSinceProvider._(argument: since, from: this);

  @override
  String toString() => r'listeningSinceProvider';
}

/// Listening stats and You's week (S-62, S-15; WI-048): every counted play
/// from [from] to [until] with its track.

@ProviderFor(listenedPlays)
final listenedPlaysProvider = ListenedPlaysFamily._();

/// Listening stats and You's week (S-62, S-15; WI-048): every counted play
/// from [from] to [until] with its track.

final class ListenedPlaysProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ListenedPlay>>,
          List<ListenedPlay>,
          Stream<List<ListenedPlay>>
        >
    with
        $FutureModifier<List<ListenedPlay>>,
        $StreamProvider<List<ListenedPlay>> {
  /// Listening stats and You's week (S-62, S-15; WI-048): every counted play
  /// from [from] to [until] with its track.
  ListenedPlaysProvider._({
    required ListenedPlaysFamily super.from,
    required ({DateTime from, DateTime until}) super.argument,
  }) : super(
         retry: null,
         name: r'listenedPlaysProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$listenedPlaysHash();

  @override
  String toString() {
    return r'listenedPlaysProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<ListenedPlay>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ListenedPlay>> create(Ref ref) {
    final argument = this.argument as ({DateTime from, DateTime until});
    return listenedPlays(ref, from: argument.from, until: argument.until);
  }

  @override
  bool operator ==(Object other) {
    return other is ListenedPlaysProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$listenedPlaysHash() => r'21932922664d490f2fa135fa0e006d58ad7b5b19';

/// Listening stats and You's week (S-62, S-15; WI-048): every counted play
/// from [from] to [until] with its track.

final class ListenedPlaysFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<ListenedPlay>>,
          ({DateTime from, DateTime until})
        > {
  ListenedPlaysFamily._()
    : super(
        retry: null,
        name: r'listenedPlaysProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Listening stats and You's week (S-62, S-15; WI-048): every counted play
  /// from [from] to [until] with its track.

  ListenedPlaysProvider call({
    required DateTime from,
    required DateTime until,
  }) =>
      ListenedPlaysProvider._(argument: (from: from, until: until), from: this);

  @override
  String toString() => r'listenedPlaysProvider';
}

/// The Library's Pinned row (S-13).

@ProviderFor(pinnedItems)
final pinnedItemsProvider = PinnedItemsProvider._();

/// The Library's Pinned row (S-13).

final class PinnedItemsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PinnedItem>>,
          List<PinnedItem>,
          Stream<List<PinnedItem>>
        >
    with $FutureModifier<List<PinnedItem>>, $StreamProvider<List<PinnedItem>> {
  /// The Library's Pinned row (S-13).
  PinnedItemsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinnedItemsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinnedItemsHash();

  @$internal
  @override
  $StreamProviderElement<List<PinnedItem>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PinnedItem>> create(Ref ref) {
    return pinnedItems(ref);
  }
}

String _$pinnedItemsHash() => r'2dd9d2899b02525ac888c8106a62b3c55dc37e51';

/// Whether [target] is pinned ("Pin" / "Unpin" in options).

@ProviderFor(isPinned)
final isPinnedProvider = IsPinnedFamily._();

/// Whether [target] is pinned ("Pin" / "Unpin" in options).

final class IsPinnedProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether [target] is pinned ("Pin" / "Unpin" in options).
  IsPinnedProvider._({
    required IsPinnedFamily super.from,
    required PinTarget super.argument,
  }) : super(
         retry: null,
         name: r'isPinnedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$isPinnedHash();

  @override
  String toString() {
    return r'isPinnedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    final argument = this.argument as PinTarget;
    return isPinned(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is IsPinnedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$isPinnedHash() => r'c69544af0a1eba0dcba9eac16a8e1f2a763678c0';

/// Whether [target] is pinned ("Pin" / "Unpin" in options).

final class IsPinnedFamily extends $Family
    with $FunctionalFamilyOverride<Stream<bool>, PinTarget> {
  IsPinnedFamily._()
    : super(
        retry: null,
        name: r'isPinnedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether [target] is pinned ("Pin" / "Unpin" in options).

  IsPinnedProvider call(PinTarget target) =>
      IsPinnedProvider._(argument: target, from: this);

  @override
  String toString() => r'isPinnedProvider';
}

@ProviderFor(album)
final albumProvider = AlbumFamily._();

final class AlbumProvider
    extends $FunctionalProvider<AsyncValue<Album?>, Album?, Stream<Album?>>
    with $FutureModifier<Album?>, $StreamProvider<Album?> {
  AlbumProvider._({
    required AlbumFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'albumProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$albumHash();

  @override
  String toString() {
    return r'albumProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Album?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Album?> create(Ref ref) {
    final argument = this.argument as MediaId;
    return album(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AlbumProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$albumHash() => r'54cf4bfda824f89b82ea967df5390c003b905024';

final class AlbumFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Album?>, MediaId> {
  AlbumFamily._()
    : super(
        retry: null,
        name: r'albumProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AlbumProvider call(MediaId id) => AlbumProvider._(argument: id, from: this);

  @override
  String toString() => r'albumProvider';
}

@ProviderFor(albumTracks)
final albumTracksProvider = AlbumTracksFamily._();

final class AlbumTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  AlbumTracksProvider._({
    required AlbumTracksFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'albumTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$albumTracksHash();

  @override
  String toString() {
    return r'albumTracksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as MediaId;
    return albumTracks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AlbumTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$albumTracksHash() => r'5b31bf308b9c0a4ec15acdda0ae9cf3c66956b71';

final class AlbumTracksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Track>>, MediaId> {
  AlbumTracksFamily._()
    : super(
        retry: null,
        name: r'albumTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AlbumTracksProvider call(MediaId albumId) =>
      AlbumTracksProvider._(argument: albumId, from: this);

  @override
  String toString() => r'albumTracksProvider';
}

@ProviderFor(artist)
final artistProvider = ArtistFamily._();

final class ArtistProvider
    extends $FunctionalProvider<AsyncValue<Artist?>, Artist?, Stream<Artist?>>
    with $FutureModifier<Artist?>, $StreamProvider<Artist?> {
  ArtistProvider._({
    required ArtistFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'artistProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artistHash();

  @override
  String toString() {
    return r'artistProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Artist?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Artist?> create(Ref ref) {
    final argument = this.argument as MediaId;
    return artist(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtistProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artistHash() => r'eeae59ee24e17cd25041493c88a31b6c94be3649';

final class ArtistFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Artist?>, MediaId> {
  ArtistFamily._()
    : super(
        retry: null,
        name: r'artistProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ArtistProvider call(MediaId id) => ArtistProvider._(argument: id, from: this);

  @override
  String toString() => r'artistProvider';
}

@ProviderFor(artistAlbums)
final artistAlbumsProvider = ArtistAlbumsFamily._();

final class ArtistAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Album>>,
          List<Album>,
          Stream<List<Album>>
        >
    with $FutureModifier<List<Album>>, $StreamProvider<List<Album>> {
  ArtistAlbumsProvider._({
    required ArtistAlbumsFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'artistAlbumsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artistAlbumsHash();

  @override
  String toString() {
    return r'artistAlbumsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Album>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Album>> create(Ref ref) {
    final argument = this.argument as MediaId;
    return artistAlbums(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtistAlbumsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artistAlbumsHash() => r'488753a53cec5dfc48a8b61807286a0eb0112ca5';

final class ArtistAlbumsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Album>>, MediaId> {
  ArtistAlbumsFamily._()
    : super(
        retry: null,
        name: r'artistAlbumsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ArtistAlbumsProvider call(MediaId artistId) =>
      ArtistAlbumsProvider._(argument: artistId, from: this);

  @override
  String toString() => r'artistAlbumsProvider';
}

@ProviderFor(artistPopularTracks)
final artistPopularTracksProvider = ArtistPopularTracksFamily._();

final class ArtistPopularTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  ArtistPopularTracksProvider._({
    required ArtistPopularTracksFamily super.from,
    required (MediaId, {int limit}) super.argument,
  }) : super(
         retry: null,
         name: r'artistPopularTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artistPopularTracksHash();

  @override
  String toString() {
    return r'artistPopularTracksProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as (MediaId, {int limit});
    return artistPopularTracks(ref, argument.$1, limit: argument.limit);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtistPopularTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artistPopularTracksHash() =>
    r'2c81442e248abf30c0325f0ee9874e42bb6504e6';

final class ArtistPopularTracksFamily extends $Family
    with
        $FunctionalFamilyOverride<Stream<List<Track>>, (MediaId, {int limit})> {
  ArtistPopularTracksFamily._()
    : super(
        retry: null,
        name: r'artistPopularTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ArtistPopularTracksProvider call(MediaId artistId, {int limit = 5}) =>
      ArtistPopularTracksProvider._(
        argument: (artistId, limit: limit),
        from: this,
      );

  @override
  String toString() => r'artistPopularTracksProvider';
}

@ProviderFor(artistTracks)
final artistTracksProvider = ArtistTracksFamily._();

final class ArtistTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  ArtistTracksProvider._({
    required ArtistTracksFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'artistTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artistTracksHash();

  @override
  String toString() {
    return r'artistTracksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as MediaId;
    return artistTracks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ArtistTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artistTracksHash() => r'4029f18b71d7757e37189f50983cc8afa7ca8776';

final class ArtistTracksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Track>>, MediaId> {
  ArtistTracksFamily._()
    : super(
        retry: null,
        name: r'artistTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ArtistTracksProvider call(MediaId artistId) =>
      ArtistTracksProvider._(argument: artistId, from: this);

  @override
  String toString() => r'artistTracksProvider';
}

@ProviderFor(genreTracks)
final genreTracksProvider = GenreTracksFamily._();

final class GenreTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  GenreTracksProvider._({
    required GenreTracksFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'genreTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreTracksHash();

  @override
  String toString() {
    return r'genreTracksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as String;
    return genreTracks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GenreTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreTracksHash() => r'b41a268d73b0d99149c0603b7fec9e2dfd41a737';

final class GenreTracksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Track>>, String> {
  GenreTracksFamily._()
    : super(
        retry: null,
        name: r'genreTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GenreTracksProvider call(String genre) =>
      GenreTracksProvider._(argument: genre, from: this);

  @override
  String toString() => r'genreTracksProvider';
}

@ProviderFor(genrePopularTracks)
final genrePopularTracksProvider = GenrePopularTracksFamily._();

final class GenrePopularTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  GenrePopularTracksProvider._({
    required GenrePopularTracksFamily super.from,
    required (String, {int limit}) super.argument,
  }) : super(
         retry: null,
         name: r'genrePopularTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genrePopularTracksHash();

  @override
  String toString() {
    return r'genrePopularTracksProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as (String, {int limit});
    return genrePopularTracks(ref, argument.$1, limit: argument.limit);
  }

  @override
  bool operator ==(Object other) {
    return other is GenrePopularTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genrePopularTracksHash() =>
    r'fcd141c4f210d95c9535ff7f57b59babe5930a5d';

final class GenrePopularTracksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Track>>, (String, {int limit})> {
  GenrePopularTracksFamily._()
    : super(
        retry: null,
        name: r'genrePopularTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GenrePopularTracksProvider call(String genre, {int limit = 5}) =>
      GenrePopularTracksProvider._(argument: (genre, limit: limit), from: this);

  @override
  String toString() => r'genrePopularTracksProvider';
}

@ProviderFor(genreNewAlbums)
final genreNewAlbumsProvider = GenreNewAlbumsFamily._();

final class GenreNewAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Album>>,
          List<Album>,
          Stream<List<Album>>
        >
    with $FutureModifier<List<Album>>, $StreamProvider<List<Album>> {
  GenreNewAlbumsProvider._({
    required GenreNewAlbumsFamily super.from,
    required (String, {int limit}) super.argument,
  }) : super(
         retry: null,
         name: r'genreNewAlbumsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreNewAlbumsHash();

  @override
  String toString() {
    return r'genreNewAlbumsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<Album>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Album>> create(Ref ref) {
    final argument = this.argument as (String, {int limit});
    return genreNewAlbums(ref, argument.$1, limit: argument.limit);
  }

  @override
  bool operator ==(Object other) {
    return other is GenreNewAlbumsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreNewAlbumsHash() => r'd2cfefeb5c32c398c4a66fb2fbf66b2f81ef429c';

final class GenreNewAlbumsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Album>>, (String, {int limit})> {
  GenreNewAlbumsFamily._()
    : super(
        retry: null,
        name: r'genreNewAlbumsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GenreNewAlbumsProvider call(String genre, {int limit = 10}) =>
      GenreNewAlbumsProvider._(argument: (genre, limit: limit), from: this);

  @override
  String toString() => r'genreNewAlbumsProvider';
}

@ProviderFor(genreArtists)
final genreArtistsProvider = GenreArtistsFamily._();

final class GenreArtistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Artist>>,
          List<Artist>,
          Stream<List<Artist>>
        >
    with $FutureModifier<List<Artist>>, $StreamProvider<List<Artist>> {
  GenreArtistsProvider._({
    required GenreArtistsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'genreArtistsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreArtistsHash();

  @override
  String toString() {
    return r'genreArtistsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Artist>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Artist>> create(Ref ref) {
    final argument = this.argument as String;
    return genreArtists(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GenreArtistsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreArtistsHash() => r'0a9cd406b626503838e792a9e3cf65b1d8ecbb2d';

final class GenreArtistsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Artist>>, String> {
  GenreArtistsFamily._()
    : super(
        retry: null,
        name: r'genreArtistsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GenreArtistsProvider call(String genre) =>
      GenreArtistsProvider._(argument: genre, from: this);

  @override
  String toString() => r'genreArtistsProvider';
}

/// WI-045: a group of genres together (S-23 shows a mood as its genres).

@ProviderFor(genreGroupPopularTracks)
final genreGroupPopularTracksProvider = GenreGroupPopularTracksFamily._();

/// WI-045: a group of genres together (S-23 shows a mood as its genres).

final class GenreGroupPopularTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  /// WI-045: a group of genres together (S-23 shows a mood as its genres).
  GenreGroupPopularTracksProvider._({
    required GenreGroupPopularTracksFamily super.from,
    required (GenreGroup, {int limit}) super.argument,
  }) : super(
         retry: null,
         name: r'genreGroupPopularTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreGroupPopularTracksHash();

  @override
  String toString() {
    return r'genreGroupPopularTracksProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    final argument = this.argument as (GenreGroup, {int limit});
    return genreGroupPopularTracks(ref, argument.$1, limit: argument.limit);
  }

  @override
  bool operator ==(Object other) {
    return other is GenreGroupPopularTracksProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreGroupPopularTracksHash() =>
    r'9979a7f0e68df9e7de06a86e60f7a7fd3cba31af';

/// WI-045: a group of genres together (S-23 shows a mood as its genres).

final class GenreGroupPopularTracksFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<Track>>,
          (GenreGroup, {int limit})
        > {
  GenreGroupPopularTracksFamily._()
    : super(
        retry: null,
        name: r'genreGroupPopularTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// WI-045: a group of genres together (S-23 shows a mood as its genres).

  GenreGroupPopularTracksProvider call(GenreGroup genres, {int limit = 5}) =>
      GenreGroupPopularTracksProvider._(
        argument: (genres, limit: limit),
        from: this,
      );

  @override
  String toString() => r'genreGroupPopularTracksProvider';
}

@ProviderFor(genreGroupNewAlbums)
final genreGroupNewAlbumsProvider = GenreGroupNewAlbumsFamily._();

final class GenreGroupNewAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Album>>,
          List<Album>,
          Stream<List<Album>>
        >
    with $FutureModifier<List<Album>>, $StreamProvider<List<Album>> {
  GenreGroupNewAlbumsProvider._({
    required GenreGroupNewAlbumsFamily super.from,
    required (GenreGroup, {int limit}) super.argument,
  }) : super(
         retry: null,
         name: r'genreGroupNewAlbumsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreGroupNewAlbumsHash();

  @override
  String toString() {
    return r'genreGroupNewAlbumsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<Album>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Album>> create(Ref ref) {
    final argument = this.argument as (GenreGroup, {int limit});
    return genreGroupNewAlbums(ref, argument.$1, limit: argument.limit);
  }

  @override
  bool operator ==(Object other) {
    return other is GenreGroupNewAlbumsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreGroupNewAlbumsHash() =>
    r'a82658d167d42029fc4f68f7196d72a7d09cd8fe';

final class GenreGroupNewAlbumsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<Album>>,
          (GenreGroup, {int limit})
        > {
  GenreGroupNewAlbumsFamily._()
    : super(
        retry: null,
        name: r'genreGroupNewAlbumsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GenreGroupNewAlbumsProvider call(GenreGroup genres, {int limit = 10}) =>
      GenreGroupNewAlbumsProvider._(
        argument: (genres, limit: limit),
        from: this,
      );

  @override
  String toString() => r'genreGroupNewAlbumsProvider';
}

@ProviderFor(genreGroupArtists)
final genreGroupArtistsProvider = GenreGroupArtistsFamily._();

final class GenreGroupArtistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Artist>>,
          List<Artist>,
          Stream<List<Artist>>
        >
    with $FutureModifier<List<Artist>>, $StreamProvider<List<Artist>> {
  GenreGroupArtistsProvider._({
    required GenreGroupArtistsFamily super.from,
    required GenreGroup super.argument,
  }) : super(
         retry: null,
         name: r'genreGroupArtistsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreGroupArtistsHash();

  @override
  String toString() {
    return r'genreGroupArtistsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Artist>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Artist>> create(Ref ref) {
    final argument = this.argument as GenreGroup;
    return genreGroupArtists(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GenreGroupArtistsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreGroupArtistsHash() => r'730a0ea896333d5c47bc9fd49ee99f4694988fe7';

final class GenreGroupArtistsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Artist>>, GenreGroup> {
  GenreGroupArtistsFamily._()
    : super(
        retry: null,
        name: r'genreGroupArtistsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GenreGroupArtistsProvider call(GenreGroup genres) =>
      GenreGroupArtistsProvider._(argument: genres, from: this);

  @override
  String toString() => r'genreGroupArtistsProvider';
}

@ProviderFor(folderRoots)
final folderRootsProvider = FolderRootsProvider._();

final class FolderRootsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FolderRoot>>,
          List<FolderRoot>,
          Stream<List<FolderRoot>>
        >
    with $FutureModifier<List<FolderRoot>>, $StreamProvider<List<FolderRoot>> {
  FolderRootsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderRootsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderRootsHash();

  @$internal
  @override
  $StreamProviderElement<List<FolderRoot>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<FolderRoot>> create(Ref ref) {
    return folderRoots(ref);
  }
}

String _$folderRootsHash() => r'5d031fec0f5801ee71534f892f1325495917d801';

@ProviderFor(folderContents)
final folderContentsProvider = FolderContentsFamily._();

final class FolderContentsProvider
    extends
        $FunctionalProvider<
          AsyncValue<FolderContents?>,
          FolderContents?,
          Stream<FolderContents?>
        >
    with $FutureModifier<FolderContents?>, $StreamProvider<FolderContents?> {
  FolderContentsProvider._({
    required FolderContentsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'folderContentsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$folderContentsHash();

  @override
  String toString() {
    return r'folderContentsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<FolderContents?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<FolderContents?> create(Ref ref) {
    final argument = this.argument as String;
    return folderContents(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FolderContentsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$folderContentsHash() => r'f98f78c1e536c8da0bf80a049b2dd71dc1ff81d6';

final class FolderContentsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<FolderContents?>, String> {
  FolderContentsFamily._()
    : super(
        retry: null,
        name: r'folderContentsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FolderContentsProvider call(String path) =>
      FolderContentsProvider._(argument: path, from: this);

  @override
  String toString() => r'folderContentsProvider';
}

/// What the library's files take on the phone, in bytes: the scanned sizes
/// added up (a file without one counts 0). Settings' Storage (WI-039).

@ProviderFor(librarySizeBytes)
final librarySizeBytesProvider = LibrarySizeBytesProvider._();

/// What the library's files take on the phone, in bytes: the scanned sizes
/// added up (a file without one counts 0). Settings' Storage (WI-039).

final class LibrarySizeBytesProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// What the library's files take on the phone, in bytes: the scanned sizes
  /// added up (a file without one counts 0). Settings' Storage (WI-039).
  LibrarySizeBytesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'librarySizeBytesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$librarySizeBytesHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return librarySizeBytes(ref);
  }
}

String _$librarySizeBytesHash() => r'5ef3ee6477b5a30937af5c0b739bf42ada63643a';
