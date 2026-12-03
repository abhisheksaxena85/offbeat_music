// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_access_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The empty Library's access state and actions. Kept while the empty
/// Library shows; a scan it started runs to its end even when the Library
/// fills and the block goes.

@ProviderFor(LibraryAccessController)
final libraryAccessControllerProvider = LibraryAccessControllerProvider._();

/// The empty Library's access state and actions. Kept while the empty
/// Library shows; a scan it started runs to its end even when the Library
/// fills and the block goes.
final class LibraryAccessControllerProvider
    extends $NotifierProvider<LibraryAccessController, LibraryAccessStep> {
  /// The empty Library's access state and actions. Kept while the empty
  /// Library shows; a scan it started runs to its end even when the Library
  /// fills and the block goes.
  LibraryAccessControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryAccessControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryAccessControllerHash();

  @$internal
  @override
  LibraryAccessController create() => LibraryAccessController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryAccessStep value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryAccessStep>(value),
    );
  }
}

String _$libraryAccessControllerHash() =>
    r'276f715b77bcadc9b1cb965a6ad43d152e49f695';

/// The empty Library's access state and actions. Kept while the empty
/// Library shows; a scan it started runs to its end even when the Library
/// fills and the block goes.

abstract class _$LibraryAccessController extends $Notifier<LibraryAccessStep> {
  LibraryAccessStep build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LibraryAccessStep, LibraryAccessStep>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LibraryAccessStep, LibraryAccessStep>,
              LibraryAccessStep,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
