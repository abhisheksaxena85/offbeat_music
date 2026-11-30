// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(playEventRepository)
final playEventRepositoryProvider = PlayEventRepositoryProvider._();

final class PlayEventRepositoryProvider
    extends
        $FunctionalProvider<
          PlayEventRepository,
          PlayEventRepository,
          PlayEventRepository
        >
    with $Provider<PlayEventRepository> {
  PlayEventRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playEventRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playEventRepositoryHash();

  @$internal
  @override
  $ProviderElement<PlayEventRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlayEventRepository create(Ref ref) {
    return playEventRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayEventRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayEventRepository>(value),
    );
  }
}

String _$playEventRepositoryHash() =>
    r'14cb07208274abf388c030e507307ee29e818461';

/// How many times the track [trackId] has been played (counted plays).

@ProviderFor(playCount)
final playCountProvider = PlayCountFamily._();

/// How many times the track [trackId] has been played (counted plays).

final class PlayCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// How many times the track [trackId] has been played (counted plays).
  PlayCountProvider._({
    required PlayCountFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'playCountProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$playCountHash();

  @override
  String toString() {
    return r'playCountProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    final argument = this.argument as MediaId;
    return playCount(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PlayCountProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$playCountHash() => r'c1887f02d7e0859226598e7721383c80283356d8';

/// How many times the track [trackId] has been played (counted plays).

final class PlayCountFamily extends $Family
    with $FunctionalFamilyOverride<Stream<int>, MediaId> {
  PlayCountFamily._()
    : super(
        retry: null,
        name: r'playCountProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// How many times the track [trackId] has been played (counted plays).

  PlayCountProvider call(MediaId trackId) =>
      PlayCountProvider._(argument: trackId, from: this);

  @override
  String toString() => r'playCountProvider';
}
