// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'output_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The connected outputs as rows, now and whenever they change.

@ProviderFor(outputRows)
final outputRowsProvider = OutputRowsProvider._();

/// The connected outputs as rows, now and whenever they change.

final class OutputRowsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<OutputRow>>,
          List<OutputRow>,
          Stream<List<OutputRow>>
        >
    with $FutureModifier<List<OutputRow>>, $StreamProvider<List<OutputRow>> {
  /// The connected outputs as rows, now and whenever they change.
  OutputRowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'outputRowsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$outputRowsHash();

  @$internal
  @override
  $StreamProviderElement<List<OutputRow>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<OutputRow>> create(Ref ref) {
    return outputRows(ref);
  }
}

String _$outputRowsHash() => r'ffe5ef59d55d0639bee8ac8c9822358616644c6c';

@ProviderFor(outputActions)
final outputActionsProvider = OutputActionsProvider._();

final class OutputActionsProvider
    extends $FunctionalProvider<OutputActions, OutputActions, OutputActions>
    with $Provider<OutputActions> {
  OutputActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'outputActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$outputActionsHash();

  @$internal
  @override
  $ProviderElement<OutputActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OutputActions create(Ref ref) {
    return outputActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OutputActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OutputActions>(value),
    );
  }
}

String _$outputActionsHash() => r'bcee1adda2d27f6098c8cad6749846c544693a09';
