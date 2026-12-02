// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyric_share_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The system share sheet (share_plus, WI-038); tests replace it.

@ProviderFor(imageSharer)
final imageSharerProvider = ImageSharerProvider._();

/// The system share sheet (share_plus, WI-038); tests replace it.

final class ImageSharerProvider
    extends $FunctionalProvider<ImageSharer, ImageSharer, ImageSharer>
    with $Provider<ImageSharer> {
  /// The system share sheet (share_plus, WI-038); tests replace it.
  ImageSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'imageSharerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$imageSharerHash();

  @$internal
  @override
  $ProviderElement<ImageSharer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ImageSharer create(Ref ref) {
    return imageSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ImageSharer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ImageSharer>(value),
    );
  }
}

String _$imageSharerHash() => r'ea5695645a73361b6549ae046390ea6e19ca58ce';
