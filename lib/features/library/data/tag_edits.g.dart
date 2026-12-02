// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tag_edits.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the tag editor keeps the pictures chosen as a song's artwork
/// (`<app support>/track_artwork/`).

@ProviderFor(trackArtworkStore)
final trackArtworkStoreProvider = TrackArtworkStoreProvider._();

/// Where the tag editor keeps the pictures chosen as a song's artwork
/// (`<app support>/track_artwork/`).

final class TrackArtworkStoreProvider
    extends
        $FunctionalProvider<
          PlaylistCoverStore,
          PlaylistCoverStore,
          PlaylistCoverStore
        >
    with $Provider<PlaylistCoverStore> {
  /// Where the tag editor keeps the pictures chosen as a song's artwork
  /// (`<app support>/track_artwork/`).
  TrackArtworkStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackArtworkStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackArtworkStoreHash();

  @$internal
  @override
  $ProviderElement<PlaylistCoverStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlaylistCoverStore create(Ref ref) {
    return trackArtworkStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaylistCoverStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaylistCoverStore>(value),
    );
  }
}

String _$trackArtworkStoreHash() => r'f3d81a72d439c3b2706dcba76a607e763cb2f4ad';

@ProviderFor(tagEdits)
final tagEditsProvider = TagEditsProvider._();

final class TagEditsProvider
    extends $FunctionalProvider<TagEdits, TagEdits, TagEdits>
    with $Provider<TagEdits> {
  TagEditsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tagEditsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tagEditsHash();

  @$internal
  @override
  $ProviderElement<TagEdits> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TagEdits create(Ref ref) {
    return tagEdits(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TagEdits value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TagEdits>(value),
    );
  }
}

String _$tagEditsHash() => r'4d743f8ad5ca67a32746633b2d1aab1e8223308d';
