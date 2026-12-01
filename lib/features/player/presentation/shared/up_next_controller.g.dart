// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'up_next_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What plays after the current track, in play order (with repeat all, the
/// tracks before it follow): the "Next up" rows.

@ProviderFor(upNextEntries)
final upNextEntriesProvider = UpNextEntriesProvider._();

/// What plays after the current track, in play order (with repeat all, the
/// tracks before it follow): the "Next up" rows.

final class UpNextEntriesProvider
    extends
        $FunctionalProvider<
          List<UpNextEntry>,
          List<UpNextEntry>,
          List<UpNextEntry>
        >
    with $Provider<List<UpNextEntry>> {
  /// What plays after the current track, in play order (with repeat all, the
  /// tracks before it follow): the "Next up" rows.
  UpNextEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upNextEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upNextEntriesHash();

  @$internal
  @override
  $ProviderElement<List<UpNextEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<UpNextEntry> create(Ref ref) {
    return upNextEntries(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<UpNextEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<UpNextEntry>>(value),
    );
  }
}

String _$upNextEntriesHash() => r'8e1e4ef167eb262c63ccb2ad965c5118037cea11';

/// Studio's saved queues, newest first (empty while they load).

@ProviderFor(upNextSavedQueues)
final upNextSavedQueuesProvider = UpNextSavedQueuesProvider._();

/// Studio's saved queues, newest first (empty while they load).

final class UpNextSavedQueuesProvider
    extends
        $FunctionalProvider<
          List<SavedQueue>,
          List<SavedQueue>,
          List<SavedQueue>
        >
    with $Provider<List<SavedQueue>> {
  /// Studio's saved queues, newest first (empty while they load).
  UpNextSavedQueuesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upNextSavedQueuesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upNextSavedQueuesHash();

  @$internal
  @override
  $ProviderElement<List<SavedQueue>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<SavedQueue> create(Ref ref) {
    return upNextSavedQueues(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<SavedQueue> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<SavedQueue>>(value),
    );
  }
}

String _$upNextSavedQueuesHash() => r'da7e2d513bb38daccb015458dbcd6994d3f079a5';

/// Kept alive: a command may finish after the sheet closed (a saved
/// queue's delete runs when its undo bar goes).

@ProviderFor(upNextActions)
final upNextActionsProvider = UpNextActionsProvider._();

/// Kept alive: a command may finish after the sheet closed (a saved
/// queue's delete runs when its undo bar goes).

final class UpNextActionsProvider
    extends $FunctionalProvider<UpNextActions, UpNextActions, UpNextActions>
    with $Provider<UpNextActions> {
  /// Kept alive: a command may finish after the sheet closed (a saved
  /// queue's delete runs when its undo bar goes).
  UpNextActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upNextActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upNextActionsHash();

  @$internal
  @override
  $ProviderElement<UpNextActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UpNextActions create(Ref ref) {
    return upNextActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpNextActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpNextActions>(value),
    );
  }
}

String _$upNextActionsHash() => r'f72cbc55244e43761466735ea601507f6416a337';
