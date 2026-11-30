// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's single [GoRouter].
///
/// WI-014 skeleton: three placeholder routes and an error page. The shells,
/// first-run and mode redirects (ADR-003) arrive in WI-026 to WI-029.
///
/// Debug builds also have the component gallery at [GalleryPage.location]
/// (WI-018); release and profile builds leave the route, and the gallery
/// code, out.

@ProviderFor(router)
final routerProvider = RouterProvider._();

/// The app's single [GoRouter].
///
/// WI-014 skeleton: three placeholder routes and an error page. The shells,
/// first-run and mode redirects (ADR-003) arrive in WI-026 to WI-029.
///
/// Debug builds also have the component gallery at [GalleryPage.location]
/// (WI-018); release and profile builds leave the route, and the gallery
/// code, out.

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// The app's single [GoRouter].
  ///
  /// WI-014 skeleton: three placeholder routes and an error page. The shells,
  /// first-run and mode redirects (ADR-003) arrive in WI-026 to WI-029.
  ///
  /// Debug builds also have the component gallery at [GalleryPage.location]
  /// (WI-018); release and profile builds leave the route, and the gallery
  /// code, out.
  RouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routerHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return router(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$routerHash() => r'845d24614415861edf997fe43987d0f06f4ef926';
