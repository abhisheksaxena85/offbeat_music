// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'equalizer_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The output the equalizer's settings belong to now: where music plays,
/// the speaker until the first reading (or when outputs cannot be read).

@ProviderFor(equalizerOutput)
final equalizerOutputProvider = EqualizerOutputProvider._();

/// The output the equalizer's settings belong to now: where music plays,
/// the speaker until the first reading (or when outputs cannot be read).

final class EqualizerOutputProvider
    extends $FunctionalProvider<AudioOutput, AudioOutput, AudioOutput>
    with $Provider<AudioOutput> {
  /// The output the equalizer's settings belong to now: where music plays,
  /// the speaker until the first reading (or when outputs cannot be read).
  EqualizerOutputProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'equalizerOutputProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$equalizerOutputHash();

  @$internal
  @override
  $ProviderElement<AudioOutput> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AudioOutput create(Ref ref) {
    return equalizerOutput(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AudioOutput value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AudioOutput>(value),
    );
  }
}

String _$equalizerOutputHash() => r'6902aed48e9c7e041d7ee94d566ecea9c4f0d91d';

/// The equalizer settings of the output music plays to now.

@ProviderFor(currentEq)
final currentEqProvider = CurrentEqProvider._();

/// The equalizer settings of the output music plays to now.

final class CurrentEqProvider
    extends $FunctionalProvider<EqSettings, EqSettings, EqSettings>
    with $Provider<EqSettings> {
  /// The equalizer settings of the output music plays to now.
  CurrentEqProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentEqProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentEqHash();

  @$internal
  @override
  $ProviderElement<EqSettings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EqSettings create(Ref ref) {
    return currentEq(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EqSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EqSettings>(value),
    );
  }
}

String _$currentEqHash() => r'511713a9a3828f4fce35f03ecd305a4f4310d373';

/// How the device's equalizer bands sit in the seven-slot layout, once
/// the player has loaded audio for the first time; null when there is no
/// device equalizer. Screens show [EqBandMapping.design] until then.

@ProviderFor(equalizerMapping)
final equalizerMappingProvider = EqualizerMappingProvider._();

/// How the device's equalizer bands sit in the seven-slot layout, once
/// the player has loaded audio for the first time; null when there is no
/// device equalizer. Screens show [EqBandMapping.design] until then.

final class EqualizerMappingProvider
    extends
        $FunctionalProvider<
          AsyncValue<EqBandMapping?>,
          EqBandMapping?,
          FutureOr<EqBandMapping?>
        >
    with $FutureModifier<EqBandMapping?>, $FutureProvider<EqBandMapping?> {
  /// How the device's equalizer bands sit in the seven-slot layout, once
  /// the player has loaded audio for the first time; null when there is no
  /// device equalizer. Screens show [EqBandMapping.design] until then.
  EqualizerMappingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'equalizerMappingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$equalizerMappingHash();

  @$internal
  @override
  $FutureProviderElement<EqBandMapping?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<EqBandMapping?> create(Ref ref) {
    return equalizerMapping(ref);
  }
}

String _$equalizerMappingHash() => r'e7c6311183e50688b6956ce5e45b8442e8b3f9c4';

/// Plays the current output's equalizer settings on the device's
/// equalizer, now and on every change of the settings or of the output
/// (headphones in, speaker again). Start-up reads it once; it then runs for
/// the life of the app. A change the device refuses is logged; the next one
/// tries again.
///
/// It listens through the container, not `ref.listen`: Riverpod pauses a
/// provider's own listeners while nothing listens to it, and after S-01
/// nothing listens to start-up's `appReady`.
///
/// It also starts [effectsSyncProvider] (WI-058): Bass boost and Wider
/// stereo are the equalizer's switches and start with it, before playback.

@ProviderFor(equalizerSync)
final equalizerSyncProvider = EqualizerSyncProvider._();

/// Plays the current output's equalizer settings on the device's
/// equalizer, now and on every change of the settings or of the output
/// (headphones in, speaker again). Start-up reads it once; it then runs for
/// the life of the app. A change the device refuses is logged; the next one
/// tries again.
///
/// It listens through the container, not `ref.listen`: Riverpod pauses a
/// provider's own listeners while nothing listens to it, and after S-01
/// nothing listens to start-up's `appReady`.
///
/// It also starts [effectsSyncProvider] (WI-058): Bass boost and Wider
/// stereo are the equalizer's switches and start with it, before playback.

final class EqualizerSyncProvider extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Plays the current output's equalizer settings on the device's
  /// equalizer, now and on every change of the settings or of the output
  /// (headphones in, speaker again). Start-up reads it once; it then runs for
  /// the life of the app. A change the device refuses is logged; the next one
  /// tries again.
  ///
  /// It listens through the container, not `ref.listen`: Riverpod pauses a
  /// provider's own listeners while nothing listens to it, and after S-01
  /// nothing listens to start-up's `appReady`.
  ///
  /// It also starts [effectsSyncProvider] (WI-058): Bass boost and Wider
  /// stereo are the equalizer's switches and start with it, before playback.
  EqualizerSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'equalizerSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$equalizerSyncHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return equalizerSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$equalizerSyncHash() => r'05cf9c30c4927183e0ca9319b8df2c60e9c23496';
