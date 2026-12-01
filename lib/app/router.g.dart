// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's single [GoRouter].
///
/// First run (WI-026): `/start` is S-01 Launch, which replaces itself with
/// Welcome (or, after first run, the chosen mode's Home) once the app has
/// started. Welcome fades in, then S-06 Choose your mode and S-03 Music
/// access; these stay outside both shells.
///
/// The two shells (ADR-003, WI-027): `/s/...` Simple and `/x/...` Studio,
/// each a `StatefulShellRoute.indexedStack` with every screen of the route
/// table (`routes/route_table.dart`) below every tab ([shellRoute]). The
/// shells and most pages are placeholders until WI-028 onwards.
///
/// Redirects ([AppRedirects]): the `offbeat://now-playing` deep link opens
/// Now Playing in the stored mode's shell; until start-up and first run are
/// finished every other location goes to `/start`; a location in the other
/// mode's shell goes to the same screen in the stored mode's shell.
///
/// Debug builds also have the component gallery at [GalleryPage.location]
/// (WI-018); release and profile builds leave the route, and the gallery
/// code, out.

@ProviderFor(router)
final routerProvider = RouterProvider._();

/// The app's single [GoRouter].
///
/// First run (WI-026): `/start` is S-01 Launch, which replaces itself with
/// Welcome (or, after first run, the chosen mode's Home) once the app has
/// started. Welcome fades in, then S-06 Choose your mode and S-03 Music
/// access; these stay outside both shells.
///
/// The two shells (ADR-003, WI-027): `/s/...` Simple and `/x/...` Studio,
/// each a `StatefulShellRoute.indexedStack` with every screen of the route
/// table (`routes/route_table.dart`) below every tab ([shellRoute]). The
/// shells and most pages are placeholders until WI-028 onwards.
///
/// Redirects ([AppRedirects]): the `offbeat://now-playing` deep link opens
/// Now Playing in the stored mode's shell; until start-up and first run are
/// finished every other location goes to `/start`; a location in the other
/// mode's shell goes to the same screen in the stored mode's shell.
///
/// Debug builds also have the component gallery at [GalleryPage.location]
/// (WI-018); release and profile builds leave the route, and the gallery
/// code, out.

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// The app's single [GoRouter].
  ///
  /// First run (WI-026): `/start` is S-01 Launch, which replaces itself with
  /// Welcome (or, after first run, the chosen mode's Home) once the app has
  /// started. Welcome fades in, then S-06 Choose your mode and S-03 Music
  /// access; these stay outside both shells.
  ///
  /// The two shells (ADR-003, WI-027): `/s/...` Simple and `/x/...` Studio,
  /// each a `StatefulShellRoute.indexedStack` with every screen of the route
  /// table (`routes/route_table.dart`) below every tab ([shellRoute]). The
  /// shells and most pages are placeholders until WI-028 onwards.
  ///
  /// Redirects ([AppRedirects]): the `offbeat://now-playing` deep link opens
  /// Now Playing in the stored mode's shell; until start-up and first run are
  /// finished every other location goes to `/start`; a location in the other
  /// mode's shell goes to the same screen in the stored mode's shell.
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

String _$routerHash() => r'0a2d6c8b6ac453e46ae3f4960634ec583628bcf5';
