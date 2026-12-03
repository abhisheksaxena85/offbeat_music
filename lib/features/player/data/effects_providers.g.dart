// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'effects_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The effects this phone can play: S-50 shows a switch only for these.
/// None when the phone cannot be asked (logged).

@ProviderFor(availableEffects)
final availableEffectsProvider = AvailableEffectsProvider._();

/// The effects this phone can play: S-50 shows a switch only for these.
/// None when the phone cannot be asked (logged).

final class AvailableEffectsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Set<SoundEffect>>,
          Set<SoundEffect>,
          FutureOr<Set<SoundEffect>>
        >
    with $FutureModifier<Set<SoundEffect>>, $FutureProvider<Set<SoundEffect>> {
  /// The effects this phone can play: S-50 shows a switch only for these.
  /// None when the phone cannot be asked (logged).
  AvailableEffectsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'availableEffectsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$availableEffectsHash();

  @$internal
  @override
  $FutureProviderElement<Set<SoundEffect>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Set<SoundEffect>> create(Ref ref) {
    return availableEffects(ref);
  }
}

String _$availableEffectsHash() => r'36bb9a54b11bfb9d890b593c1bd3aa99704d892b';

/// The effect switches of the output music plays to now.

@ProviderFor(currentEffects)
final currentEffectsProvider = CurrentEffectsProvider._();

/// The effect switches of the output music plays to now.

final class CurrentEffectsProvider
    extends $FunctionalProvider<EffectSettings, EffectSettings, EffectSettings>
    with $Provider<EffectSettings> {
  /// The effect switches of the output music plays to now.
  CurrentEffectsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentEffectsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentEffectsHash();

  @$internal
  @override
  $ProviderElement<EffectSettings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EffectSettings create(Ref ref) {
    return currentEffects(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EffectSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EffectSettings>(value),
    );
  }
}

String _$currentEffectsHash() => r'36f8f55c869b64cd57c4d4acd65765c0dc99d6cb';

/// Plays the current output's effects on the device, now and on every
/// change of the switches or of the output, for the life of the app. A
/// change the device refuses is logged; the next one tries again. Listens
/// through the container, as `equalizerSyncProvider` does.

@ProviderFor(effectsSync)
final effectsSyncProvider = EffectsSyncProvider._();

/// Plays the current output's effects on the device, now and on every
/// change of the switches or of the output, for the life of the app. A
/// change the device refuses is logged; the next one tries again. Listens
/// through the container, as `equalizerSyncProvider` does.

final class EffectsSyncProvider extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Plays the current output's effects on the device, now and on every
  /// change of the switches or of the output, for the life of the app. A
  /// change the device refuses is logged; the next one tries again. Listens
  /// through the container, as `equalizerSyncProvider` does.
  EffectsSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'effectsSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$effectsSyncHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return effectsSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$effectsSyncHash() => r'26b24159f1cf6df2b78b151798c779262d9d529a';

/// The phone's Mono audio (S-51, ADR-011).

@ProviderFor(systemMono)
final systemMonoProvider = SystemMonoProvider._();

/// The phone's Mono audio (S-51, ADR-011).

final class SystemMonoProvider
    extends $FunctionalProvider<SystemMono, SystemMono, SystemMono>
    with $Provider<SystemMono> {
  /// The phone's Mono audio (S-51, ADR-011).
  SystemMonoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemMonoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemMonoHash();

  @$internal
  @override
  $ProviderElement<SystemMono> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SystemMono create(Ref ref) {
    return systemMono(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemMono value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemMono>(value),
    );
  }
}

String _$systemMonoHash() => r'360f844a805f2f3910ca80c566801a0b741992be';

/// Whether the phone's Mono audio is on; null when the phone does not tell
/// (or cannot be asked). S-51 reads it again when the app comes back from
/// Accessibility settings (invalidate it).

@ProviderFor(monoAudio)
final monoAudioProvider = MonoAudioProvider._();

/// Whether the phone's Mono audio is on; null when the phone does not tell
/// (or cannot be asked). S-51 reads it again when the app comes back from
/// Accessibility settings (invalidate it).

final class MonoAudioProvider
    extends $FunctionalProvider<AsyncValue<bool?>, bool?, FutureOr<bool?>>
    with $FutureModifier<bool?>, $FutureProvider<bool?> {
  /// Whether the phone's Mono audio is on; null when the phone does not tell
  /// (or cannot be asked). S-51 reads it again when the app comes back from
  /// Accessibility settings (invalidate it).
  MonoAudioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'monoAudioProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$monoAudioHash();

  @$internal
  @override
  $FutureProviderElement<bool?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool?> create(Ref ref) {
    return monoAudio(ref);
  }
}

String _$monoAudioHash() => r'1756bf396e3f62833544b94730f6468ebe3af4fc';
