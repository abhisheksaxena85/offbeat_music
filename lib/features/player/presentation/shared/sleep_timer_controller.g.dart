// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sleep_timer_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sleepTimerActions)
final sleepTimerActionsProvider = SleepTimerActionsProvider._();

final class SleepTimerActionsProvider
    extends
        $FunctionalProvider<
          SleepTimerActions,
          SleepTimerActions,
          SleepTimerActions
        >
    with $Provider<SleepTimerActions> {
  SleepTimerActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerActionsHash();

  @$internal
  @override
  $ProviderElement<SleepTimerActions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SleepTimerActions create(Ref ref) {
    return sleepTimerActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SleepTimerActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SleepTimerActions>(value),
    );
  }
}

String _$sleepTimerActionsHash() => r'ac0895cc0558589edf7a81f0f7aea805ed8a398c';
