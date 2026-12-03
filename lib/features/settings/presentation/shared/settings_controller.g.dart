// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The clock "Today" and "Yesterday" are read against; tests override it.

@ProviderFor(settingsNow)
final settingsNowProvider = SettingsNowProvider._();

/// The clock "Today" and "Yesterday" are read against; tests override it.

final class SettingsNowProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// The clock "Today" and "Yesterday" are read against; tests override it.
  SettingsNowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsNowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsNowHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return settingsNow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$settingsNowHash() => r'7ab677c7081ab77e71cbf0c60fc7ddbaab09952c';

/// "Scan for new music": reads the files changed since the last scan (an
/// incremental scan; the Library follows as it writes). A scan already
/// running (start-up's) is not an error: its time is stored all the same.
/// Kept while the app runs, so leaving Settings does not stop the scan.

@ProviderFor(SettingsScan)
final settingsScanProvider = SettingsScanProvider._();

/// "Scan for new music": reads the files changed since the last scan (an
/// incremental scan; the Library follows as it writes). A scan already
/// running (start-up's) is not an error: its time is stored all the same.
/// Kept while the app runs, so leaving Settings does not stop the scan.
final class SettingsScanProvider
    extends $NotifierProvider<SettingsScan, SettingsScanStep> {
  /// "Scan for new music": reads the files changed since the last scan (an
  /// incremental scan; the Library follows as it writes). A scan already
  /// running (start-up's) is not an error: its time is stored all the same.
  /// Kept while the app runs, so leaving Settings does not stop the scan.
  SettingsScanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsScanProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsScanHash();

  @$internal
  @override
  SettingsScan create() => SettingsScan();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsScanStep value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsScanStep>(value),
    );
  }
}

String _$settingsScanHash() => r'053a56f28a0ace2ff7074e043e2284668c8af074';

/// "Scan for new music": reads the files changed since the last scan (an
/// incremental scan; the Library follows as it writes). A scan already
/// running (start-up's) is not an error: its time is stored all the same.
/// Kept while the app runs, so leaving Settings does not stop the scan.

abstract class _$SettingsScan extends $Notifier<SettingsScanStep> {
  SettingsScanStep build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SettingsScanStep, SettingsScanStep>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SettingsScanStep, SettingsScanStep>,
              SettingsScanStep,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// What the caches take, in bytes: the album artwork thumbnails (WI-022),
/// the waveforms (WI-036) and the visualizer's spectra (WI-059). Studio's
/// Storage (ADR-008: it replaces "Downloads and storage"). Not retried on
/// failure: reading local folders again would fail the same way.

@ProviderFor(settingsCacheBytes)
final settingsCacheBytesProvider = SettingsCacheBytesProvider._();

/// What the caches take, in bytes: the album artwork thumbnails (WI-022),
/// the waveforms (WI-036) and the visualizer's spectra (WI-059). Studio's
/// Storage (ADR-008: it replaces "Downloads and storage"). Not retried on
/// failure: reading local folders again would fail the same way.

final class SettingsCacheBytesProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// What the caches take, in bytes: the album artwork thumbnails (WI-022),
  /// the waveforms (WI-036) and the visualizer's spectra (WI-059). Studio's
  /// Storage (ADR-008: it replaces "Downloads and storage"). Not retried on
  /// failure: reading local folders again would fail the same way.
  SettingsCacheBytesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'settingsCacheBytesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsCacheBytesHash();

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    return settingsCacheBytes(ref);
  }
}

String _$settingsCacheBytesHash() =>
    r'cadabcccdd3637d5089346f84a2bde7a6c4df7af';

/// [clearSettingsCaches] for a widget. Kept alive: the work goes on after
/// the sheet that asked for it closes.

@ProviderFor(settingsClearCache)
final settingsClearCacheProvider = SettingsClearCacheProvider._();

/// [clearSettingsCaches] for a widget. Kept alive: the work goes on after
/// the sheet that asked for it closes.

final class SettingsClearCacheProvider
    extends
        $FunctionalProvider<
          Future<void> Function(),
          Future<void> Function(),
          Future<void> Function()
        >
    with $Provider<Future<void> Function()> {
  /// [clearSettingsCaches] for a widget. Kept alive: the work goes on after
  /// the sheet that asked for it closes.
  SettingsClearCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsClearCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsClearCacheHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function() create(Ref ref) {
    return settingsClearCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<void> Function()>(value),
    );
  }
}

String _$settingsClearCacheHash() =>
    r'a81d7da55b79ea07e064454fc5e8cd77633c56f6';
