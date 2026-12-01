// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'artist_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The artist [artistId] with its songs, popular songs and albums; null
/// when the artist is not in the library. Play, Shuffle and a popular song
/// start a queue with the artist as its source (WI-055).

@ProviderFor(ArtistController)
final artistControllerProvider = ArtistControllerFamily._();

/// The artist [artistId] with its songs, popular songs and albums; null
/// when the artist is not in the library. Play, Shuffle and a popular song
/// start a queue with the artist as its source (WI-055).
final class ArtistControllerProvider
    extends $AsyncNotifierProvider<ArtistController, ArtistContent?> {
  /// The artist [artistId] with its songs, popular songs and albums; null
  /// when the artist is not in the library. Play, Shuffle and a popular song
  /// start a queue with the artist as its source (WI-055).
  ArtistControllerProvider._({
    required ArtistControllerFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'artistControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artistControllerHash();

  @override
  String toString() {
    return r'artistControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ArtistController create() => ArtistController();

  @override
  bool operator ==(Object other) {
    return other is ArtistControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artistControllerHash() => r'668bd4eb540894784ddced05c5e94f8998e0cf60';

/// The artist [artistId] with its songs, popular songs and albums; null
/// when the artist is not in the library. Play, Shuffle and a popular song
/// start a queue with the artist as its source (WI-055).

final class ArtistControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ArtistController,
          AsyncValue<ArtistContent?>,
          ArtistContent?,
          FutureOr<ArtistContent?>,
          MediaId
        > {
  ArtistControllerFamily._()
    : super(
        retry: null,
        name: r'artistControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The artist [artistId] with its songs, popular songs and albums; null
  /// when the artist is not in the library. Play, Shuffle and a popular song
  /// start a queue with the artist as its source (WI-055).

  ArtistControllerProvider call(MediaId artistId) =>
      ArtistControllerProvider._(argument: artistId, from: this);

  @override
  String toString() => r'artistControllerProvider';
}

/// The artist [artistId] with its songs, popular songs and albums; null
/// when the artist is not in the library. Play, Shuffle and a popular song
/// start a queue with the artist as its source (WI-055).

abstract class _$ArtistController extends $AsyncNotifier<ArtistContent?> {
  late final _$args = ref.$arg as MediaId;
  MediaId get artistId => _$args;

  FutureOr<ArtistContent?> build(MediaId artistId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ArtistContent?>, ArtistContent?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ArtistContent?>, ArtistContent?>,
              AsyncValue<ArtistContent?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Studio's "Fans also like" for [artistId] ([similarArtists]: the artists
/// sharing its genres), each with its newest album.

@ProviderFor(similarArtistsOf)
final similarArtistsOfProvider = SimilarArtistsOfFamily._();

/// Studio's "Fans also like" for [artistId] ([similarArtists]: the artists
/// sharing its genres), each with its newest album.

final class SimilarArtistsOfProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SimilarArtist>>,
          List<SimilarArtist>,
          FutureOr<List<SimilarArtist>>
        >
    with
        $FutureModifier<List<SimilarArtist>>,
        $FutureProvider<List<SimilarArtist>> {
  /// Studio's "Fans also like" for [artistId] ([similarArtists]: the artists
  /// sharing its genres), each with its newest album.
  SimilarArtistsOfProvider._({
    required SimilarArtistsOfFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'similarArtistsOfProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$similarArtistsOfHash();

  @override
  String toString() {
    return r'similarArtistsOfProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<SimilarArtist>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<SimilarArtist>> create(Ref ref) {
    final argument = this.argument as MediaId;
    return similarArtistsOf(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SimilarArtistsOfProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$similarArtistsOfHash() => r'95e9941f4e48e6c12f519c29df450ad02d1d0b3e';

/// Studio's "Fans also like" for [artistId] ([similarArtists]: the artists
/// sharing its genres), each with its newest album.

final class SimilarArtistsOfFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<SimilarArtist>>, MediaId> {
  SimilarArtistsOfFamily._()
    : super(
        retry: null,
        name: r'similarArtistsOfProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Studio's "Fans also like" for [artistId] ([similarArtists]: the artists
  /// sharing its genres), each with its newest album.

  SimilarArtistsOfProvider call(MediaId artistId) =>
      SimilarArtistsOfProvider._(argument: artistId, from: this);

  @override
  String toString() => r'similarArtistsOfProvider';
}
