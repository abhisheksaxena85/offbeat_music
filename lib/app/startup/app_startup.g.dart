// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_startup.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How start-up opens the services; tests override it.

@ProviderFor(appStartupSteps)
final appStartupStepsProvider = AppStartupStepsProvider._();

/// How start-up opens the services; tests override it.

final class AppStartupStepsProvider
    extends
        $FunctionalProvider<AppStartupSteps, AppStartupSteps, AppStartupSteps>
    with $Provider<AppStartupSteps> {
  /// How start-up opens the services; tests override it.
  AppStartupStepsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appStartupStepsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appStartupStepsHash();

  @$internal
  @override
  $ProviderElement<AppStartupSteps> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppStartupSteps create(Ref ref) {
    return appStartupSteps(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppStartupSteps value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppStartupSteps>(value),
    );
  }
}

String _$appStartupStepsHash() => r'c417e2696905ac37ac1a570496ad9fb44baa2280';

/// Start-up's timeline; `main.dart` overrides it with the one it started
/// first thing.

@ProviderFor(startupTimeline)
final startupTimelineProvider = StartupTimelineProvider._();

/// Start-up's timeline; `main.dart` overrides it with the one it started
/// first thing.

final class StartupTimelineProvider
    extends
        $FunctionalProvider<StartupTimeline, StartupTimeline, StartupTimeline>
    with $Provider<StartupTimeline> {
  /// Start-up's timeline; `main.dart` overrides it with the one it started
  /// first thing.
  StartupTimelineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'startupTimelineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startupTimelineHash();

  @$internal
  @override
  $ProviderElement<StartupTimeline> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StartupTimeline create(Ref ref) {
    return startupTimeline(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StartupTimeline value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StartupTimeline>(value),
    );
  }
}

String _$startupTimelineHash() => r'a7640846ffd6be9d0e54fe0394a3419558523599';

/// Opens the database, loads the settings store and starts the audio
/// service. The database is closed when the provider is disposed.

@ProviderFor(appServices)
final appServicesProvider = AppServicesProvider._();

/// Opens the database, loads the settings store and starts the audio
/// service. The database is closed when the provider is disposed.

final class AppServicesProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppServices>,
          AppServices,
          FutureOr<AppServices>
        >
    with $FutureModifier<AppServices>, $FutureProvider<AppServices> {
  /// Opens the database, loads the settings store and starts the audio
  /// service. The database is closed when the provider is disposed.
  AppServicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'appServicesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appServicesHash();

  @$internal
  @override
  $FutureProviderElement<AppServices> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppServices> create(Ref ref) {
    return appServices(ref);
  }
}

String _$appServicesHash() => r'f9fd80f5d36b1d8927699b4bbad52d9c6f0b94da';

/// Done when the app can leave S-01: the services are open, plays are
/// recorded, the last session is restored (paused) and the home-screen
/// widgets follow playback (WI-050). Then starts the
/// background rescan ([startupRescanProvider]).
///
/// A session that cannot be restored is logged and skipped: the app still
/// starts (without keeping the session for this run).

@ProviderFor(appReady)
final appReadyProvider = AppReadyProvider._();

/// Done when the app can leave S-01: the services are open, plays are
/// recorded, the last session is restored (paused) and the home-screen
/// widgets follow playback (WI-050). Then starts the
/// background rescan ([startupRescanProvider]).
///
/// A session that cannot be restored is logged and skipped: the app still
/// starts (without keeping the session for this run).

final class AppReadyProvider
    extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// Done when the app can leave S-01: the services are open, plays are
  /// recorded, the last session is restored (paused) and the home-screen
  /// widgets follow playback (WI-050). Then starts the
  /// background rescan ([startupRescanProvider]).
  ///
  /// A session that cannot be restored is logged and skipped: the app still
  /// starts (without keeping the session for this run).
  AppReadyProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'appReadyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appReadyHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return appReady(ref);
  }
}

String _$appReadyHash() => r'7fa7ce762e6dec5e2b0b0455bd03c7fdbd82dc41';

/// The rescan start-up runs after [appReadyProvider]: only when access to the
/// music library is already granted (start-up never asks; S-03 does). Null
/// when it did not run. Changed and new files are read, gone ones removed
/// (`LibraryScanner.scan`); screens watching the library update as it
/// writes.

@ProviderFor(startupRescan)
final startupRescanProvider = StartupRescanProvider._();

/// The rescan start-up runs after [appReadyProvider]: only when access to the
/// music library is already granted (start-up never asks; S-03 does). Null
/// when it did not run. Changed and new files are read, gone ones removed
/// (`LibraryScanner.scan`); screens watching the library update as it
/// writes.

final class StartupRescanProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScanResult?>,
          ScanResult?,
          FutureOr<ScanResult?>
        >
    with $FutureModifier<ScanResult?>, $FutureProvider<ScanResult?> {
  /// The rescan start-up runs after [appReadyProvider]: only when access to the
  /// music library is already granted (start-up never asks; S-03 does). Null
  /// when it did not run. Changed and new files are read, gone ones removed
  /// (`LibraryScanner.scan`); screens watching the library update as it
  /// writes.
  StartupRescanProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'startupRescanProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startupRescanHash();

  @$internal
  @override
  $FutureProviderElement<ScanResult?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ScanResult?> create(Ref ref) {
    return startupRescan(ref);
  }
}

String _$startupRescanHash() => r'6f2b9ca351f8bed850050c258522013887ef3246';
