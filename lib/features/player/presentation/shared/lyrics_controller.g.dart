// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The current track's lyrics for the Lyrics tab: null while they load.

@ProviderFor(lyricsLines)
final lyricsLinesProvider = LyricsLinesProvider._();

/// The current track's lyrics for the Lyrics tab: null while they load.

final class LyricsLinesProvider
    extends $FunctionalProvider<LyricLines?, LyricLines?, LyricLines?>
    with $Provider<LyricLines?> {
  /// The current track's lyrics for the Lyrics tab: null while they load.
  LyricsLinesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lyricsLinesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lyricsLinesHash();

  @$internal
  @override
  $ProviderElement<LyricLines?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LyricLines? create(Ref ref) {
    return lyricsLines(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LyricLines? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LyricLines?>(value),
    );
  }
}

String _$lyricsLinesHash() => r'c87d45752afbd92990ed3e46c4b17fa252e67501';

/// The line sung now (synced lyrics only): the last line started at the
/// position; null before the first line, for plain lyrics and without
/// lyrics. Changes only when the line does, not on every tick.

@ProviderFor(lyricsCurrentLine)
final lyricsCurrentLineProvider = LyricsCurrentLineProvider._();

/// The line sung now (synced lyrics only): the last line started at the
/// position; null before the first line, for plain lyrics and without
/// lyrics. Changes only when the line does, not on every tick.

final class LyricsCurrentLineProvider
    extends $FunctionalProvider<int?, int?, int?>
    with $Provider<int?> {
  /// The line sung now (synced lyrics only): the last line started at the
  /// position; null before the first line, for plain lyrics and without
  /// lyrics. Changes only when the line does, not on every tick.
  LyricsCurrentLineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lyricsCurrentLineProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lyricsCurrentLineHash();

  @$internal
  @override
  $ProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int? create(Ref ref) {
    return lyricsCurrentLine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$lyricsCurrentLineHash() => r'194364ccfaac845652271b0c524968df36ca3408';

@ProviderFor(lyricsActions)
final lyricsActionsProvider = LyricsActionsProvider._();

final class LyricsActionsProvider
    extends $FunctionalProvider<LyricsActions, LyricsActions, LyricsActions>
    with $Provider<LyricsActions> {
  LyricsActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lyricsActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lyricsActionsHash();

  @$internal
  @override
  $ProviderElement<LyricsActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LyricsActions create(Ref ref) {
    return lyricsActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LyricsActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LyricsActions>(value),
    );
  }
}

String _$lyricsActionsHash() => r'a5a311b845301b947b1a1e6499946499acf7e735';

/// The lines picked for the lyric share card (Studio's Lyrics tab, WI-049),
/// by index: a long press picks or unpicks a line, and once one is picked a
/// tap does too. Empty again when the lyrics change (another song).
/// At most [LyricsSelection.maxLines]; a pick beyond that is refused.

@ProviderFor(LyricsSelection)
final lyricsSelectionProvider = LyricsSelectionProvider._();

/// The lines picked for the lyric share card (Studio's Lyrics tab, WI-049),
/// by index: a long press picks or unpicks a line, and once one is picked a
/// tap does too. Empty again when the lyrics change (another song).
/// At most [LyricsSelection.maxLines]; a pick beyond that is refused.
final class LyricsSelectionProvider
    extends $NotifierProvider<LyricsSelection, Set<int>> {
  /// The lines picked for the lyric share card (Studio's Lyrics tab, WI-049),
  /// by index: a long press picks or unpicks a line, and once one is picked a
  /// tap does too. Empty again when the lyrics change (another song).
  /// At most [LyricsSelection.maxLines]; a pick beyond that is refused.
  LyricsSelectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lyricsSelectionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lyricsSelectionHash();

  @$internal
  @override
  LyricsSelection create() => LyricsSelection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<int>>(value),
    );
  }
}

String _$lyricsSelectionHash() => r'd5f5c8e2aa60440f0dc701616cfee78f2db0500a';

/// The lines picked for the lyric share card (Studio's Lyrics tab, WI-049),
/// by index: a long press picks or unpicks a line, and once one is picked a
/// tap does too. Empty again when the lyrics change (another song).
/// At most [LyricsSelection.maxLines]; a pick beyond that is refused.

abstract class _$LyricsSelection extends $Notifier<Set<int>> {
  Set<int> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<int>, Set<int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<int>, Set<int>>,
              Set<int>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
