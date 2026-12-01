// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_access_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How many songs and albums the library holds, watched: S-03's line under
/// the progress ("1,248 songs in 96 albums so far"). Albums are counted from
/// the tracks' album ids, because the scanner rebuilds the albums table only
/// when a scan ends while it writes tracks batch by batch. (Local to first
/// run; the Library screens get their counts with WI-033.)

@ProviderFor(libraryCounts)
final libraryCountsProvider = LibraryCountsProvider._();

/// How many songs and albums the library holds, watched: S-03's line under
/// the progress ("1,248 songs in 96 albums so far"). Albums are counted from
/// the tracks' album ids, because the scanner rebuilds the albums table only
/// when a scan ends while it writes tracks batch by batch. (Local to first
/// run; the Library screens get their counts with WI-033.)

final class LibraryCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<({int albums, int songs})>,
          ({int albums, int songs}),
          Stream<({int albums, int songs})>
        >
    with
        $FutureModifier<({int albums, int songs})>,
        $StreamProvider<({int albums, int songs})> {
  /// How many songs and albums the library holds, watched: S-03's line under
  /// the progress ("1,248 songs in 96 albums so far"). Albums are counted from
  /// the tracks' album ids, because the scanner rebuilds the albums table only
  /// when a scan ends while it writes tracks batch by batch. (Local to first
  /// run; the Library screens get their counts with WI-033.)
  LibraryCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryCountsHash();

  @$internal
  @override
  $StreamProviderElement<({int albums, int songs})> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<({int albums, int songs})> create(Ref ref) {
    return libraryCounts(ref);
  }
}

String _$libraryCountsHash() => r'caa13e84e1640ff8d844b8f9706bc4b03ab7172a';

/// S-03's logic: asks for access, runs the first scan with progress, and
/// finishes first run. Kept alive for the whole first run, so going back to
/// the mode question during a scan and answering again shows the same scan
/// (the scanner runs one scan at a time).
///
/// Start-up never asks for access; this is the only place that does.

@ProviderFor(MusicAccessController)
final musicAccessControllerProvider = MusicAccessControllerProvider._();

/// S-03's logic: asks for access, runs the first scan with progress, and
/// finishes first run. Kept alive for the whole first run, so going back to
/// the mode question during a scan and answering again shows the same scan
/// (the scanner runs one scan at a time).
///
/// Start-up never asks for access; this is the only place that does.
final class MusicAccessControllerProvider
    extends $NotifierProvider<MusicAccessController, MusicAccessState> {
  /// S-03's logic: asks for access, runs the first scan with progress, and
  /// finishes first run. Kept alive for the whole first run, so going back to
  /// the mode question during a scan and answering again shows the same scan
  /// (the scanner runs one scan at a time).
  ///
  /// Start-up never asks for access; this is the only place that does.
  MusicAccessControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicAccessControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicAccessControllerHash();

  @$internal
  @override
  MusicAccessController create() => MusicAccessController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicAccessState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicAccessState>(value),
    );
  }
}

String _$musicAccessControllerHash() =>
    r'1ac1629b7ae2033efe304ed2a814e2bbc9d19ef3';

/// S-03's logic: asks for access, runs the first scan with progress, and
/// finishes first run. Kept alive for the whole first run, so going back to
/// the mode question during a scan and answering again shows the same scan
/// (the scanner runs one scan at a time).
///
/// Start-up never asks for access; this is the only place that does.

abstract class _$MusicAccessController extends $Notifier<MusicAccessState> {
  MusicAccessState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicAccessState, MusicAccessState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicAccessState, MusicAccessState>,
              MusicAccessState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
