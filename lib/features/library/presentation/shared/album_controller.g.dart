// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'album_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The album [albumId] and its tracks; null when the album is not in the
/// library (removed by a rescan). Play, Shuffle and a tapped track start
/// the album as the queue with the album as its source (WI-055).

@ProviderFor(AlbumController)
final albumControllerProvider = AlbumControllerFamily._();

/// The album [albumId] and its tracks; null when the album is not in the
/// library (removed by a rescan). Play, Shuffle and a tapped track start
/// the album as the queue with the album as its source (WI-055).
final class AlbumControllerProvider
    extends $AsyncNotifierProvider<AlbumController, AlbumContent?> {
  /// The album [albumId] and its tracks; null when the album is not in the
  /// library (removed by a rescan). Play, Shuffle and a tapped track start
  /// the album as the queue with the album as its source (WI-055).
  AlbumControllerProvider._({
    required AlbumControllerFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'albumControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$albumControllerHash();

  @override
  String toString() {
    return r'albumControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  AlbumController create() => AlbumController();

  @override
  bool operator ==(Object other) {
    return other is AlbumControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$albumControllerHash() => r'c59f132b3b10d0329b90f9065851d7fddd1025af';

/// The album [albumId] and its tracks; null when the album is not in the
/// library (removed by a rescan). Play, Shuffle and a tapped track start
/// the album as the queue with the album as its source (WI-055).

final class AlbumControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          AlbumController,
          AsyncValue<AlbumContent?>,
          AlbumContent?,
          FutureOr<AlbumContent?>,
          MediaId
        > {
  AlbumControllerFamily._()
    : super(
        retry: null,
        name: r'albumControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The album [albumId] and its tracks; null when the album is not in the
  /// library (removed by a rescan). Play, Shuffle and a tapped track start
  /// the album as the queue with the album as its source (WI-055).

  AlbumControllerProvider call(MediaId albumId) =>
      AlbumControllerProvider._(argument: albumId, from: this);

  @override
  String toString() => r'albumControllerProvider';
}

/// The album [albumId] and its tracks; null when the album is not in the
/// library (removed by a rescan). Play, Shuffle and a tapped track start
/// the album as the queue with the album as its source (WI-055).

abstract class _$AlbumController extends $AsyncNotifier<AlbumContent?> {
  late final _$args = ref.$arg as MediaId;
  MediaId get albumId => _$args;

  FutureOr<AlbumContent?> build(MediaId albumId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AlbumContent?>, AlbumContent?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AlbumContent?>, AlbumContent?>,
              AsyncValue<AlbumContent?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
