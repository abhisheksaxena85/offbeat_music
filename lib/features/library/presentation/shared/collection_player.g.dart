// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'collection_player.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where Shuffle's first song comes from (tests give a seeded one).

@ProviderFor(shuffleStartRandom)
final shuffleStartRandomProvider = ShuffleStartRandomProvider._();

/// Where Shuffle's first song comes from (tests give a seeded one).

final class ShuffleStartRandomProvider
    extends $FunctionalProvider<math.Random, math.Random, math.Random>
    with $Provider<math.Random> {
  /// Where Shuffle's first song comes from (tests give a seeded one).
  ShuffleStartRandomProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shuffleStartRandomProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shuffleStartRandomHash();

  @$internal
  @override
  $ProviderElement<math.Random> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  math.Random create(Ref ref) {
    return shuffleStartRandom(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(math.Random value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<math.Random>(value),
    );
  }
}

String _$shuffleStartRandomHash() =>
    r'b542c6148d35fb4cdd936331519843f08717efec';

@ProviderFor(collectionPlayer)
final collectionPlayerProvider = CollectionPlayerProvider._();

final class CollectionPlayerProvider
    extends
        $FunctionalProvider<
          CollectionPlayer,
          CollectionPlayer,
          CollectionPlayer
        >
    with $Provider<CollectionPlayer> {
  CollectionPlayerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'collectionPlayerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$collectionPlayerHash();

  @$internal
  @override
  $ProviderElement<CollectionPlayer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CollectionPlayer create(Ref ref) {
    return collectionPlayer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CollectionPlayer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CollectionPlayer>(value),
    );
  }
}

String _$collectionPlayerHash() => r'b6d35c0f97c60ee1a779f873f9cca23d4ba80b92';
