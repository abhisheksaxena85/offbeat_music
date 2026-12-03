// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cast_picker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Cast section's own state and actions, while the sheet is open.

@ProviderFor(CastPickerController)
final castPickerControllerProvider = CastPickerControllerProvider._();

/// The Cast section's own state and actions, while the sheet is open.
final class CastPickerControllerProvider
    extends $NotifierProvider<CastPickerController, CastPickerState> {
  /// The Cast section's own state and actions, while the sheet is open.
  CastPickerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castPickerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castPickerControllerHash();

  @$internal
  @override
  CastPickerController create() => CastPickerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CastPickerState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CastPickerState>(value),
    );
  }
}

String _$castPickerControllerHash() =>
    r'10adbe53067dad05f240dc7c6d9356b4eb46601a';

/// The Cast section's own state and actions, while the sheet is open.

abstract class _$CastPickerController extends $Notifier<CastPickerState> {
  CastPickerState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CastPickerState, CastPickerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CastPickerState, CastPickerState>,
              CastPickerState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
