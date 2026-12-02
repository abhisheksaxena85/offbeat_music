// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'select_mode.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(selectModeActions)
final selectModeActionsProvider = SelectModeActionsProvider._();

final class SelectModeActionsProvider
    extends
        $FunctionalProvider<
          SelectModeActions,
          SelectModeActions,
          SelectModeActions
        >
    with $Provider<SelectModeActions> {
  SelectModeActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectModeActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectModeActionsHash();

  @$internal
  @override
  $ProviderElement<SelectModeActions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SelectModeActions create(Ref ref) {
    return selectModeActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SelectModeActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SelectModeActions>(value),
    );
  }
}

String _$selectModeActionsHash() => r'5fd7a1b2cc3417f72de58f4187b4565261a31d0f';
