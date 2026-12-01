// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mode_switch.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [ModeSwitch].

@ProviderFor(modeSwitch)
final modeSwitchProvider = ModeSwitchProvider._();

/// The app's [ModeSwitch].

final class ModeSwitchProvider
    extends $FunctionalProvider<ModeSwitch, ModeSwitch, ModeSwitch>
    with $Provider<ModeSwitch> {
  /// The app's [ModeSwitch].
  ModeSwitchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'modeSwitchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$modeSwitchHash();

  @$internal
  @override
  $ProviderElement<ModeSwitch> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ModeSwitch create(Ref ref) {
    return modeSwitch(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ModeSwitch value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ModeSwitch>(value),
    );
  }
}

String _$modeSwitchHash() => r'7845902948f1b7506c50e7e8d4063f0773965b96';
