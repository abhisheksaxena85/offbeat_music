// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'output_volume_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(outputVolumeControl)
final outputVolumeControlProvider = OutputVolumeControlProvider._();

final class OutputVolumeControlProvider
    extends
        $FunctionalProvider<
          OutputVolumeControl,
          OutputVolumeControl,
          OutputVolumeControl
        >
    with $Provider<OutputVolumeControl> {
  OutputVolumeControlProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'outputVolumeControlProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$outputVolumeControlHash();

  @$internal
  @override
  $ProviderElement<OutputVolumeControl> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OutputVolumeControl create(Ref ref) {
    return outputVolumeControl(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OutputVolumeControl value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OutputVolumeControl>(value),
    );
  }
}

String _$outputVolumeControlHash() =>
    r'9676a4d5d71d09e647c2d58ee28266bbe70ce2fd';

/// The phone's media volume now and on every change; loading until the
/// plugin first answers. Not retried: a plugin that fails keeps failing
/// (the slider stays disabled); the sheet reads it afresh when it opens
/// again.

@ProviderFor(outputVolume)
final outputVolumeProvider = OutputVolumeProvider._();

/// The phone's media volume now and on every change; loading until the
/// plugin first answers. Not retried: a plugin that fails keeps failing
/// (the slider stays disabled); the sheet reads it afresh when it opens
/// again.

final class OutputVolumeProvider
    extends
        $FunctionalProvider<
          AsyncValue<OutputVolume>,
          OutputVolume,
          Stream<OutputVolume>
        >
    with $FutureModifier<OutputVolume>, $StreamProvider<OutputVolume> {
  /// The phone's media volume now and on every change; loading until the
  /// plugin first answers. Not retried: a plugin that fails keeps failing
  /// (the slider stays disabled); the sheet reads it afresh when it opens
  /// again.
  OutputVolumeProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'outputVolumeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$outputVolumeHash();

  @$internal
  @override
  $StreamProviderElement<OutputVolume> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<OutputVolume> create(Ref ref) {
    return outputVolume(ref);
  }
}

String _$outputVolumeHash() => r'd798a4cc27b03bb573987b6fc935ce131f53ad0f';

@ProviderFor(outputSwitcher)
final outputSwitcherProvider = OutputSwitcherProvider._();

final class OutputSwitcherProvider
    extends $FunctionalProvider<OutputSwitcher, OutputSwitcher, OutputSwitcher>
    with $Provider<OutputSwitcher> {
  OutputSwitcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'outputSwitcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$outputSwitcherHash();

  @$internal
  @override
  $ProviderElement<OutputSwitcher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OutputSwitcher create(Ref ref) {
    return outputSwitcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OutputSwitcher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OutputSwitcher>(value),
    );
  }
}

String _$outputSwitcherHash() => r'c75ddb3fe2d86630dbbd22faf65005311cb7fb70';
