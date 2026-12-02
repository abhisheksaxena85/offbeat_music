// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The newest [historyLimit] plays, newest first.

@ProviderFor(HistoryController)
final historyControllerProvider = HistoryControllerProvider._();

/// The newest [historyLimit] plays, newest first.
final class HistoryControllerProvider
    extends $AsyncNotifierProvider<HistoryController, List<PlayedTrack>> {
  /// The newest [historyLimit] plays, newest first.
  HistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyControllerHash();

  @$internal
  @override
  HistoryController create() => HistoryController();
}

String _$historyControllerHash() => r'220342640d8201d11c930ff07e86e2a46e33e50e';

/// The newest [historyLimit] plays, newest first.

abstract class _$HistoryController extends $AsyncNotifier<List<PlayedTrack>> {
  FutureOr<List<PlayedTrack>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<PlayedTrack>>, List<PlayedTrack>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<PlayedTrack>>, List<PlayedTrack>>,
              AsyncValue<List<PlayedTrack>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
