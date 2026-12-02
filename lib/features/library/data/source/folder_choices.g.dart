// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'folder_choices.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How long a library update waits before trying again while another scan
/// runs (start-up's, "Scan for new music"); tests shorten it.

@ProviderFor(folderUpdateRetryDelay)
final folderUpdateRetryDelayProvider = FolderUpdateRetryDelayProvider._();

/// How long a library update waits before trying again while another scan
/// runs (start-up's, "Scan for new music"); tests shorten it.

final class FolderUpdateRetryDelayProvider
    extends $FunctionalProvider<Duration, Duration, Duration>
    with $Provider<Duration> {
  /// How long a library update waits before trying again while another scan
  /// runs (start-up's, "Scan for new music"); tests shorten it.
  FolderUpdateRetryDelayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderUpdateRetryDelayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderUpdateRetryDelayHash();

  @$internal
  @override
  $ProviderElement<Duration> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Duration create(Ref ref) {
    return folderUpdateRetryDelay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$folderUpdateRetryDelayHash() =>
    r'0077e01540812d5e13be41c26703c2bfa7c1dd67';

/// The stored folder rules, and the action that changes them.

@ProviderFor(FolderChoices)
final folderChoicesProvider = FolderChoicesProvider._();

/// The stored folder rules, and the action that changes them.
final class FolderChoicesProvider
    extends $NotifierProvider<FolderChoices, FolderRules> {
  /// The stored folder rules, and the action that changes them.
  FolderChoicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderChoicesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderChoicesHash();

  @$internal
  @override
  FolderChoices create() => FolderChoices();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FolderRules value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FolderRules>(value),
    );
  }
}

String _$folderChoicesHash() => r'75f8db1e38d6dbd2bbdabc531668aa160482093d';

/// The stored folder rules, and the action that changes them.

abstract class _$FolderChoices extends $Notifier<FolderRules> {
  FolderRules build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FolderRules, FolderRules>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FolderRules, FolderRules>,
              FolderRules,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
