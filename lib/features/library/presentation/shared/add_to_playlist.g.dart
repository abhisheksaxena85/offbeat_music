// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'add_to_playlist.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The sheet's state for the song [trackId] (a `MediaId` as the route
/// carries it) and what its rows do.

@ProviderFor(AddToPlaylistController)
final addToPlaylistControllerProvider = AddToPlaylistControllerFamily._();

/// The sheet's state for the song [trackId] (a `MediaId` as the route
/// carries it) and what its rows do.
final class AddToPlaylistControllerProvider
    extends $NotifierProvider<AddToPlaylistController, AddToPlaylistState> {
  /// The sheet's state for the song [trackId] (a `MediaId` as the route
  /// carries it) and what its rows do.
  AddToPlaylistControllerProvider._({
    required AddToPlaylistControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'addToPlaylistControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$addToPlaylistControllerHash();

  @override
  String toString() {
    return r'addToPlaylistControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  AddToPlaylistController create() => AddToPlaylistController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AddToPlaylistState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AddToPlaylistState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AddToPlaylistControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$addToPlaylistControllerHash() =>
    r'4a8ebc1a499121788772976085dcc21b32a16174';

/// The sheet's state for the song [trackId] (a `MediaId` as the route
/// carries it) and what its rows do.

final class AddToPlaylistControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          AddToPlaylistController,
          AddToPlaylistState,
          AddToPlaylistState,
          AddToPlaylistState,
          String
        > {
  AddToPlaylistControllerFamily._()
    : super(
        retry: null,
        name: r'addToPlaylistControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The sheet's state for the song [trackId] (a `MediaId` as the route
  /// carries it) and what its rows do.

  AddToPlaylistControllerProvider call(String trackId) =>
      AddToPlaylistControllerProvider._(argument: trackId, from: this);

  @override
  String toString() => r'addToPlaylistControllerProvider';
}

/// The sheet's state for the song [trackId] (a `MediaId` as the route
/// carries it) and what its rows do.

abstract class _$AddToPlaylistController extends $Notifier<AddToPlaylistState> {
  late final _$args = ref.$arg as String;
  String get trackId => _$args;

  AddToPlaylistState build(String trackId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AddToPlaylistState, AddToPlaylistState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AddToPlaylistState, AddToPlaylistState>,
              AddToPlaylistState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
