// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'widget_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the widgets' data is written; tests override it.

@ProviderFor(homeWidgetStore)
final homeWidgetStoreProvider = HomeWidgetStoreProvider._();

/// Where the widgets' data is written; tests override it.

final class HomeWidgetStoreProvider
    extends
        $FunctionalProvider<HomeWidgetStore, HomeWidgetStore, HomeWidgetStore>
    with $Provider<HomeWidgetStore> {
  /// Where the widgets' data is written; tests override it.
  HomeWidgetStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWidgetStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWidgetStoreHash();

  @$internal
  @override
  $ProviderElement<HomeWidgetStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HomeWidgetStore create(Ref ref) {
    return homeWidgetStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeWidgetStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeWidgetStore>(value),
    );
  }
}

String _$homeWidgetStoreHash() => r'2683294cc16fa2a154f105b33853654ed5446b40';

/// Artwork thumbnails for the widgets, in `<app support>/widgets`; tests
/// override it.

@ProviderFor(widgetThumbnails)
final widgetThumbnailsProvider = WidgetThumbnailsProvider._();

/// Artwork thumbnails for the widgets, in `<app support>/widgets`; tests
/// override it.

final class WidgetThumbnailsProvider
    extends
        $FunctionalProvider<
          WidgetThumbnails,
          WidgetThumbnails,
          WidgetThumbnails
        >
    with $Provider<WidgetThumbnails> {
  /// Artwork thumbnails for the widgets, in `<app support>/widgets`; tests
  /// override it.
  WidgetThumbnailsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'widgetThumbnailsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$widgetThumbnailsHash();

  @$internal
  @override
  $ProviderElement<WidgetThumbnails> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WidgetThumbnails create(Ref ref) {
    return widgetThumbnails(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WidgetThumbnails value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WidgetThumbnails>(value),
    );
  }
}

String _$widgetThumbnailsHash() => r'7e30c8c4e9fb557f87eaae7234fc2f68ec847f03';

/// This process's id ([WidgetKeys.processId]); tests override it.

@ProviderFor(widgetProcessId)
final widgetProcessIdProvider = WidgetProcessIdProvider._();

/// This process's id ([WidgetKeys.processId]); tests override it.

final class WidgetProcessIdProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// This process's id ([WidgetKeys.processId]); tests override it.
  WidgetProcessIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'widgetProcessIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$widgetProcessIdHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return widgetProcessId(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$widgetProcessIdHash() => r'7f5b7e11a73555f9a3536e386e078fae63059a34';

/// What the widgets show now ([WidgetSnapshot]).
///
/// The song, artist and artwork of the current item ("Nothing playing"
/// when none), play / pause, the accent palette (WI-016; the fixed colour
/// when chosen), the mode, and in Studio the progress (moving every
/// [widgetProgressTick] while playing) and the next three songs in play
/// order. Notifies only when something shown changes.

@ProviderFor(homeWidgetSnapshot)
final homeWidgetSnapshotProvider = HomeWidgetSnapshotProvider._();

/// What the widgets show now ([WidgetSnapshot]).
///
/// The song, artist and artwork of the current item ("Nothing playing"
/// when none), play / pause, the accent palette (WI-016; the fixed colour
/// when chosen), the mode, and in Studio the progress (moving every
/// [widgetProgressTick] while playing) and the next three songs in play
/// order. Notifies only when something shown changes.

final class HomeWidgetSnapshotProvider
    extends $FunctionalProvider<WidgetSnapshot, WidgetSnapshot, WidgetSnapshot>
    with $Provider<WidgetSnapshot> {
  /// What the widgets show now ([WidgetSnapshot]).
  ///
  /// The song, artist and artwork of the current item ("Nothing playing"
  /// when none), play / pause, the accent palette (WI-016; the fixed colour
  /// when chosen), the mode, and in Studio the progress (moving every
  /// [widgetProgressTick] while playing) and the next three songs in play
  /// order. Notifies only when something shown changes.
  HomeWidgetSnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWidgetSnapshotProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWidgetSnapshotHash();

  @$internal
  @override
  $ProviderElement<WidgetSnapshot> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WidgetSnapshot create(Ref ref) {
    return homeWidgetSnapshot(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WidgetSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WidgetSnapshot>(value),
    );
  }
}

String _$homeWidgetSnapshotHash() =>
    r'f88b2d74527bdbe1abe2c004fa9b0f65f270f94c';

/// Keeps the widgets up to date: writes [homeWidgetSnapshotProvider] now
/// and on every change ([HomeWidgetBridge]). Start-up reads it once; it
/// then runs for the life of the app.

@ProviderFor(homeWidgetSync)
final homeWidgetSyncProvider = HomeWidgetSyncProvider._();

/// Keeps the widgets up to date: writes [homeWidgetSnapshotProvider] now
/// and on every change ([HomeWidgetBridge]). Start-up reads it once; it
/// then runs for the life of the app.

final class HomeWidgetSyncProvider
    extends
        $FunctionalProvider<
          HomeWidgetBridge,
          HomeWidgetBridge,
          HomeWidgetBridge
        >
    with $Provider<HomeWidgetBridge> {
  /// Keeps the widgets up to date: writes [homeWidgetSnapshotProvider] now
  /// and on every change ([HomeWidgetBridge]). Start-up reads it once; it
  /// then runs for the life of the app.
  HomeWidgetSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWidgetSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWidgetSyncHash();

  @$internal
  @override
  $ProviderElement<HomeWidgetBridge> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HomeWidgetBridge create(Ref ref) {
    return homeWidgetSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeWidgetBridge value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeWidgetBridge>(value),
    );
  }
}

String _$homeWidgetSyncHash() => r'c41dd6516781d1deca4dd3ec1215fe29a2da3bdc';
