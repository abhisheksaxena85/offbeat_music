// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'like_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(likeRepository)
final likeRepositoryProvider = LikeRepositoryProvider._();

final class LikeRepositoryProvider
    extends $FunctionalProvider<LikeRepository, LikeRepository, LikeRepository>
    with $Provider<LikeRepository> {
  LikeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'likeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$likeRepositoryHash();

  @$internal
  @override
  $ProviderElement<LikeRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LikeRepository create(Ref ref) {
    return likeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LikeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LikeRepository>(value),
    );
  }
}

String _$likeRepositoryHash() => r'5b305506512bc64c28de9df19d2d8ca7d9871203';

/// Whether the track [trackId] is liked (the heart on rows and Now Playing).

@ProviderFor(isLiked)
final isLikedProvider = IsLikedFamily._();

/// Whether the track [trackId] is liked (the heart on rows and Now Playing).

final class IsLikedProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether the track [trackId] is liked (the heart on rows and Now Playing).
  IsLikedProvider._({
    required IsLikedFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'isLikedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$isLikedHash();

  @override
  String toString() {
    return r'isLikedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    final argument = this.argument as MediaId;
    return isLiked(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is IsLikedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$isLikedHash() => r'af60c5bae65dc7175148e09bd395426a88d8bbd6';

/// Whether the track [trackId] is liked (the heart on rows and Now Playing).

final class IsLikedFamily extends $Family
    with $FunctionalFamilyOverride<Stream<bool>, MediaId> {
  IsLikedFamily._()
    : super(
        retry: null,
        name: r'isLikedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the track [trackId] is liked (the heart on rows and Now Playing).

  IsLikedProvider call(MediaId trackId) =>
      IsLikedProvider._(argument: trackId, from: this);

  @override
  String toString() => r'isLikedProvider';
}

/// The "Liked songs" playlist: the liked tracks still in the library, newest
/// like first. A like stays when its track leaves the library (user data is
/// kept, WI-020) and shows again when a scan finds the track.

@ProviderFor(likedSongs)
final likedSongsProvider = LikedSongsProvider._();

/// The "Liked songs" playlist: the liked tracks still in the library, newest
/// like first. A like stays when its track leaves the library (user data is
/// kept, WI-020) and shows again when a scan finds the track.

final class LikedSongsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Track>>,
          List<Track>,
          Stream<List<Track>>
        >
    with $FutureModifier<List<Track>>, $StreamProvider<List<Track>> {
  /// The "Liked songs" playlist: the liked tracks still in the library, newest
  /// like first. A like stays when its track leaves the library (user data is
  /// kept, WI-020) and shows again when a scan finds the track.
  LikedSongsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'likedSongsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$likedSongsHash();

  @$internal
  @override
  $StreamProviderElement<List<Track>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Track>> create(Ref ref) {
    return likedSongs(ref);
  }
}

String _$likedSongsHash() => r'67246f28178a595cedbeeee8696f05d82ed1e754';

@ProviderFor(likeControls)
final likeControlsProvider = LikeControlsProvider._();

final class LikeControlsProvider
    extends $FunctionalProvider<LikeControls, LikeControls, LikeControls>
    with $Provider<LikeControls> {
  LikeControlsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'likeControlsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$likeControlsHash();

  @$internal
  @override
  $ProviderElement<LikeControls> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LikeControls create(Ref ref) {
    return likeControls(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LikeControls value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LikeControls>(value),
    );
  }
}

String _$likeControlsHash() => r'24f8ca14eec28b3bd1dc82ee6fa3f6494492dfc6';

@ProviderFor(playlistRepository)
final playlistRepositoryProvider = PlaylistRepositoryProvider._();

final class PlaylistRepositoryProvider
    extends
        $FunctionalProvider<
          PlaylistRepository,
          PlaylistRepository,
          PlaylistRepository
        >
    with $Provider<PlaylistRepository> {
  PlaylistRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playlistRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playlistRepositoryHash();

  @$internal
  @override
  $ProviderElement<PlaylistRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlaylistRepository create(Ref ref) {
    return playlistRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaylistRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaylistRepository>(value),
    );
  }
}

String _$playlistRepositoryHash() =>
    r'2ff2b093d55756e17b1b183bf7f1f9f31bccb67d';

/// The app playlist [playlistId]; null when there is none (WI-035).

@ProviderFor(appPlaylist)
final appPlaylistProvider = AppPlaylistFamily._();

/// The app playlist [playlistId]; null when there is none (WI-035).

final class AppPlaylistProvider
    extends
        $FunctionalProvider<AsyncValue<Playlist?>, Playlist?, Stream<Playlist?>>
    with $FutureModifier<Playlist?>, $StreamProvider<Playlist?> {
  /// The app playlist [playlistId]; null when there is none (WI-035).
  AppPlaylistProvider._({
    required AppPlaylistFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'appPlaylistProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$appPlaylistHash();

  @override
  String toString() {
    return r'appPlaylistProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Playlist?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Playlist?> create(Ref ref) {
    final argument = this.argument as int;
    return appPlaylist(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AppPlaylistProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$appPlaylistHash() => r'c7b5543509fa069be7d01614b877e7a4404c3809';

/// The app playlist [playlistId]; null when there is none (WI-035).

final class AppPlaylistFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Playlist?>, int> {
  AppPlaylistFamily._()
    : super(
        retry: null,
        name: r'appPlaylistProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The app playlist [playlistId]; null when there is none (WI-035).

  AppPlaylistProvider call(int playlistId) =>
      AppPlaylistProvider._(argument: playlistId, from: this);

  @override
  String toString() => r'appPlaylistProvider';
}

/// The tracks of the app playlist [playlistId] in its order, each with its
/// entry ([watchPlaylistTracks]).

@ProviderFor(appPlaylistTracks)
final appPlaylistTracksProvider = AppPlaylistTracksFamily._();

/// The tracks of the app playlist [playlistId] in its order, each with its
/// entry ([watchPlaylistTracks]).

final class AppPlaylistTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlaylistTrack>>,
          List<PlaylistTrack>,
          Stream<List<PlaylistTrack>>
        >
    with
        $FutureModifier<List<PlaylistTrack>>,
        $StreamProvider<List<PlaylistTrack>> {
  /// The tracks of the app playlist [playlistId] in its order, each with its
  /// entry ([watchPlaylistTracks]).
  AppPlaylistTracksProvider._({
    required AppPlaylistTracksFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'appPlaylistTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$appPlaylistTracksHash();

  @override
  String toString() {
    return r'appPlaylistTracksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<PlaylistTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PlaylistTrack>> create(Ref ref) {
    final argument = this.argument as int;
    return appPlaylistTracks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AppPlaylistTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$appPlaylistTracksHash() => r'873c35ac3aafd43e5ef1848ba022a88248034781';

/// The tracks of the app playlist [playlistId] in its order, each with its
/// entry ([watchPlaylistTracks]).

final class AppPlaylistTracksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<PlaylistTrack>>, int> {
  AppPlaylistTracksFamily._()
    : super(
        retry: null,
        name: r'appPlaylistTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The tracks of the app playlist [playlistId] in its order, each with its
  /// entry ([watchPlaylistTracks]).

  AppPlaylistTracksProvider call(int playlistId) =>
      AppPlaylistTracksProvider._(argument: playlistId, from: this);

  @override
  String toString() => r'appPlaylistTracksProvider';
}

@ProviderFor(playlistCoverStore)
final playlistCoverStoreProvider = PlaylistCoverStoreProvider._();

final class PlaylistCoverStoreProvider
    extends
        $FunctionalProvider<
          PlaylistCoverStore,
          PlaylistCoverStore,
          PlaylistCoverStore
        >
    with $Provider<PlaylistCoverStore> {
  PlaylistCoverStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playlistCoverStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playlistCoverStoreHash();

  @$internal
  @override
  $ProviderElement<PlaylistCoverStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlaylistCoverStore create(Ref ref) {
    return playlistCoverStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaylistCoverStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaylistCoverStore>(value),
    );
  }
}

String _$playlistCoverStoreHash() =>
    r'0d0c821e987d45a276215e59db2f19c57cb646e7';
