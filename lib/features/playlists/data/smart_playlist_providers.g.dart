// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'smart_playlist_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// "Now" for "Added within" (tests replace it).

@ProviderFor(smartPlaylistClock)
final smartPlaylistClockProvider = SmartPlaylistClockProvider._();

/// "Now" for "Added within" (tests replace it).

final class SmartPlaylistClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// "Now" for "Added within" (tests replace it).
  SmartPlaylistClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'smartPlaylistClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$smartPlaylistClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return smartPlaylistClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$smartPlaylistClockHash() =>
    r'dcd5d8c4ac0284de71179f70012a9bfc73c4bad7';

@ProviderFor(smartPlaylistRuleRepository)
final smartPlaylistRuleRepositoryProvider =
    SmartPlaylistRuleRepositoryProvider._();

final class SmartPlaylistRuleRepositoryProvider
    extends
        $FunctionalProvider<
          SmartPlaylistRuleRepository,
          SmartPlaylistRuleRepository,
          SmartPlaylistRuleRepository
        >
    with $Provider<SmartPlaylistRuleRepository> {
  SmartPlaylistRuleRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'smartPlaylistRuleRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$smartPlaylistRuleRepositoryHash();

  @$internal
  @override
  $ProviderElement<SmartPlaylistRuleRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SmartPlaylistRuleRepository create(Ref ref) {
    return smartPlaylistRuleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SmartPlaylistRuleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SmartPlaylistRuleRepository>(value),
    );
  }
}

String _$smartPlaylistRuleRepositoryHash() =>
    r'd8100a03ab9ee4512f6825591a28b50576e0bfd0';

/// The rule of the smart playlist [playlistId]; null when it has none.

@ProviderFor(smartPlaylistRule)
final smartPlaylistRuleProvider = SmartPlaylistRuleFamily._();

/// The rule of the smart playlist [playlistId]; null when it has none.

final class SmartPlaylistRuleProvider
    extends
        $FunctionalProvider<
          AsyncValue<SmartPlaylistRule?>,
          SmartPlaylistRule?,
          Stream<SmartPlaylistRule?>
        >
    with
        $FutureModifier<SmartPlaylistRule?>,
        $StreamProvider<SmartPlaylistRule?> {
  /// The rule of the smart playlist [playlistId]; null when it has none.
  SmartPlaylistRuleProvider._({
    required SmartPlaylistRuleFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'smartPlaylistRuleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$smartPlaylistRuleHash();

  @override
  String toString() {
    return r'smartPlaylistRuleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<SmartPlaylistRule?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SmartPlaylistRule?> create(Ref ref) {
    final argument = this.argument as int;
    return smartPlaylistRule(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SmartPlaylistRuleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$smartPlaylistRuleHash() => r'aea3a6a809acf5df869c081447da544ca2495ea5';

/// The rule of the smart playlist [playlistId]; null when it has none.

final class SmartPlaylistRuleFamily extends $Family
    with $FunctionalFamilyOverride<Stream<SmartPlaylistRule?>, int> {
  SmartPlaylistRuleFamily._()
    : super(
        retry: null,
        name: r'smartPlaylistRuleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The rule of the smart playlist [playlistId]; null when it has none.

  SmartPlaylistRuleProvider call(int playlistId) =>
      SmartPlaylistRuleProvider._(argument: playlistId, from: this);

  @override
  String toString() => r'smartPlaylistRuleProvider';
}

/// The songs of the smart playlist [playlistId] as its rule gives them
/// (sorted, cut to its limit), kept current; none while it has no rule.

@ProviderFor(smartPlaylistTracks)
final smartPlaylistTracksProvider = SmartPlaylistTracksFamily._();

/// The songs of the smart playlist [playlistId] as its rule gives them
/// (sorted, cut to its limit), kept current; none while it has no rule.

final class SmartPlaylistTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<SmartPlaylistResult>,
          SmartPlaylistResult,
          Stream<SmartPlaylistResult>
        >
    with
        $FutureModifier<SmartPlaylistResult>,
        $StreamProvider<SmartPlaylistResult> {
  /// The songs of the smart playlist [playlistId] as its rule gives them
  /// (sorted, cut to its limit), kept current; none while it has no rule.
  SmartPlaylistTracksProvider._({
    required SmartPlaylistTracksFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'smartPlaylistTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$smartPlaylistTracksHash();

  @override
  String toString() {
    return r'smartPlaylistTracksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<SmartPlaylistResult> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SmartPlaylistResult> create(Ref ref) {
    final argument = this.argument as int;
    return smartPlaylistTracks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SmartPlaylistTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$smartPlaylistTracksHash() =>
    r'b54fd4c6d57dbe916b7f97c14886b6401d5455b3';

/// The songs of the smart playlist [playlistId] as its rule gives them
/// (sorted, cut to its limit), kept current; none while it has no rule.

final class SmartPlaylistTracksFamily extends $Family
    with $FunctionalFamilyOverride<Stream<SmartPlaylistResult>, int> {
  SmartPlaylistTracksFamily._()
    : super(
        retry: null,
        name: r'smartPlaylistTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The songs of the smart playlist [playlistId] as its rule gives them
  /// (sorted, cut to its limit), kept current; none while it has no rule.

  SmartPlaylistTracksProvider call(int playlistId) =>
      SmartPlaylistTracksProvider._(argument: playlistId, from: this);

  @override
  String toString() => r'smartPlaylistTracksProvider';
}

/// The songs a rule being edited gives (S-52's live count and list),
/// before it is saved: [rule]'s playlist id only seeds the random sort.

@ProviderFor(smartPlaylistPreview)
final smartPlaylistPreviewProvider = SmartPlaylistPreviewFamily._();

/// The songs a rule being edited gives (S-52's live count and list),
/// before it is saved: [rule]'s playlist id only seeds the random sort.

final class SmartPlaylistPreviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<SmartPlaylistResult>,
          SmartPlaylistResult,
          Stream<SmartPlaylistResult>
        >
    with
        $FutureModifier<SmartPlaylistResult>,
        $StreamProvider<SmartPlaylistResult> {
  /// The songs a rule being edited gives (S-52's live count and list),
  /// before it is saved: [rule]'s playlist id only seeds the random sort.
  SmartPlaylistPreviewProvider._({
    required SmartPlaylistPreviewFamily super.from,
    required SmartPlaylistRule super.argument,
  }) : super(
         retry: null,
         name: r'smartPlaylistPreviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$smartPlaylistPreviewHash();

  @override
  String toString() {
    return r'smartPlaylistPreviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<SmartPlaylistResult> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SmartPlaylistResult> create(Ref ref) {
    final argument = this.argument as SmartPlaylistRule;
    return smartPlaylistPreview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SmartPlaylistPreviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$smartPlaylistPreviewHash() =>
    r'e7999f51cf26d510f7915d3c5268e774f90da277';

/// The songs a rule being edited gives (S-52's live count and list),
/// before it is saved: [rule]'s playlist id only seeds the random sort.

final class SmartPlaylistPreviewFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<SmartPlaylistResult>,
          SmartPlaylistRule
        > {
  SmartPlaylistPreviewFamily._()
    : super(
        retry: null,
        name: r'smartPlaylistPreviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The songs a rule being edited gives (S-52's live count and list),
  /// before it is saved: [rule]'s playlist id only seeds the random sort.

  SmartPlaylistPreviewProvider call(SmartPlaylistRule rule) =>
      SmartPlaylistPreviewProvider._(argument: rule, from: this);

  @override
  String toString() => r'smartPlaylistPreviewProvider';
}

@ProviderFor(smartPlaylistEditing)
final smartPlaylistEditingProvider = SmartPlaylistEditingProvider._();

final class SmartPlaylistEditingProvider
    extends
        $FunctionalProvider<
          SmartPlaylistEditing,
          SmartPlaylistEditing,
          SmartPlaylistEditing
        >
    with $Provider<SmartPlaylistEditing> {
  SmartPlaylistEditingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'smartPlaylistEditingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$smartPlaylistEditingHash();

  @$internal
  @override
  $ProviderElement<SmartPlaylistEditing> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SmartPlaylistEditing create(Ref ref) {
    return smartPlaylistEditing(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SmartPlaylistEditing value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SmartPlaylistEditing>(value),
    );
  }
}

String _$smartPlaylistEditingHash() =>
    r'a9714e5847d2b105a3f6f9f52aa3126c32620b4e';
