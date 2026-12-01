// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playlist_editor.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The phone's photo picker (Android's system picker: no permission
/// needed), scaled to at most [PlaylistEditing.coverPixels] a side.

@ProviderFor(playlistCoverPicker)
final playlistCoverPickerProvider = PlaylistCoverPickerProvider._();

/// The phone's photo picker (Android's system picker: no permission
/// needed), scaled to at most [PlaylistEditing.coverPixels] a side.

final class PlaylistCoverPickerProvider
    extends
        $FunctionalProvider<
          PlaylistCoverPicker,
          PlaylistCoverPicker,
          PlaylistCoverPicker
        >
    with $Provider<PlaylistCoverPicker> {
  /// The phone's photo picker (Android's system picker: no permission
  /// needed), scaled to at most [PlaylistEditing.coverPixels] a side.
  PlaylistCoverPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playlistCoverPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playlistCoverPickerHash();

  @$internal
  @override
  $ProviderElement<PlaylistCoverPicker> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlaylistCoverPicker create(Ref ref) {
    return playlistCoverPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaylistCoverPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaylistCoverPicker>(value),
    );
  }
}

String _$playlistCoverPickerHash() =>
    r'd27f2ab3e5fa52222f9ec4d86bd43c6eb7e45397';

@ProviderFor(playlistEditing)
final playlistEditingProvider = PlaylistEditingProvider._();

final class PlaylistEditingProvider
    extends
        $FunctionalProvider<PlaylistEditing, PlaylistEditing, PlaylistEditing>
    with $Provider<PlaylistEditing> {
  PlaylistEditingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playlistEditingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playlistEditingHash();

  @$internal
  @override
  $ProviderElement<PlaylistEditing> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaylistEditing create(Ref ref) {
    return playlistEditing(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaylistEditing value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaylistEditing>(value),
    );
  }
}

String _$playlistEditingHash() => r'b6d0ea7e694b3fdd30fe62755087b9a75ba71c1e';
