// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sleep_timer_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The handler's sleep timer.

@ProviderFor(sleepTimer)
final sleepTimerProvider = SleepTimerProvider._();

/// The handler's sleep timer.

final class SleepTimerProvider
    extends $FunctionalProvider<SleepTimer, SleepTimer, SleepTimer>
    with $Provider<SleepTimer> {
  /// The handler's sleep timer.
  SleepTimerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerHash();

  @$internal
  @override
  $ProviderElement<SleepTimer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SleepTimer create(Ref ref) {
    return sleepTimer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SleepTimer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SleepTimer>(value),
    );
  }
}

String _$sleepTimerHash() => r'84275898d2e11f8115ec64bf85dbe3ba98232180';

/// The sleep timer's state: the current one, then each change.

@ProviderFor(sleepTimerState)
final sleepTimerStateProvider = SleepTimerStateProvider._();

/// The sleep timer's state: the current one, then each change.

final class SleepTimerStateProvider
    extends
        $FunctionalProvider<
          AsyncValue<SleepTimerState>,
          SleepTimerState,
          Stream<SleepTimerState>
        >
    with $FutureModifier<SleepTimerState>, $StreamProvider<SleepTimerState> {
  /// The sleep timer's state: the current one, then each change.
  SleepTimerStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerStateHash();

  @$internal
  @override
  $StreamProviderElement<SleepTimerState> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SleepTimerState> create(Ref ref) {
    return sleepTimerState(ref);
  }
}

String _$sleepTimerStateHash() => r'872086f7bbced79b6f71d282eb776111104e5758';

/// The time a running countdown has left, moving every second while it is
/// watched; null when no countdown runs (off, or end of track).

@ProviderFor(sleepTimerRemaining)
final sleepTimerRemainingProvider = SleepTimerRemainingProvider._();

/// The time a running countdown has left, moving every second while it is
/// watched; null when no countdown runs (off, or end of track).

final class SleepTimerRemainingProvider
    extends
        $FunctionalProvider<AsyncValue<Duration?>, Duration?, Stream<Duration?>>
    with $FutureModifier<Duration?>, $StreamProvider<Duration?> {
  /// The time a running countdown has left, moving every second while it is
  /// watched; null when no countdown runs (off, or end of track).
  SleepTimerRemainingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerRemainingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerRemainingHash();

  @$internal
  @override
  $StreamProviderElement<Duration?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Duration?> create(Ref ref) {
    return sleepTimerRemaining(ref);
  }
}

String _$sleepTimerRemainingHash() =>
    r'91dad17e4792e0541c23d33b9d0de998bc7de833';
