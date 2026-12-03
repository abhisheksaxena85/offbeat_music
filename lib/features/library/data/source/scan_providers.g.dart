// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The phone's music library: MediaStore through the app's own plugin
/// (channel `offbeat/music_library`).

@ProviderFor(musicSource)
final musicSourceProvider = MusicSourceProvider._();

/// The phone's music library: MediaStore through the app's own plugin
/// (channel `offbeat/music_library`).

final class MusicSourceProvider
    extends $FunctionalProvider<MusicSource, MusicSource, MusicSource>
    with $Provider<MusicSource> {
  /// The phone's music library: MediaStore through the app's own plugin
  /// (channel `offbeat/music_library`).
  MusicSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSourceHash();

  @$internal
  @override
  $ProviderElement<MusicSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MusicSource create(Ref ref) {
    return musicSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSource>(value),
    );
  }
}

String _$musicSourceHash() => r'51fcd33f06d87b5e37bdf159239ee3207728e565';

/// The app's one library scanner (one scan at a time; a second listener
/// while a scan runs gets a `StateError`). Every scan that reads the music
/// stores when it finished (`lastScanAtSettingProvider`, WI-039: Settings'
/// "Scan for new music"), whoever started it. Every scan follows the
/// stored folder rules (WI-045: S-24 include / exclude).

@ProviderFor(libraryScanner)
final libraryScannerProvider = LibraryScannerProvider._();

/// The app's one library scanner (one scan at a time; a second listener
/// while a scan runs gets a `StateError`). Every scan that reads the music
/// stores when it finished (`lastScanAtSettingProvider`, WI-039: Settings'
/// "Scan for new music"), whoever started it. Every scan follows the
/// stored folder rules (WI-045: S-24 include / exclude).

final class LibraryScannerProvider
    extends
        $FunctionalProvider<
          AsyncValue<LibraryScanner>,
          LibraryScanner,
          FutureOr<LibraryScanner>
        >
    with $FutureModifier<LibraryScanner>, $FutureProvider<LibraryScanner> {
  /// The app's one library scanner (one scan at a time; a second listener
  /// while a scan runs gets a `StateError`). Every scan that reads the music
  /// stores when it finished (`lastScanAtSettingProvider`, WI-039: Settings'
  /// "Scan for new music"), whoever started it. Every scan follows the
  /// stored folder rules (WI-045: S-24 include / exclude).
  LibraryScannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryScannerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryScannerHash();

  @$internal
  @override
  $FutureProviderElement<LibraryScanner> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LibraryScanner> create(Ref ref) {
    return libraryScanner(ref);
  }
}

String _$libraryScannerHash() => r'0418de0524d10e1ef1a70f7ea189e0efc0260c64';

/// Whether album artwork could not be stored (WI-052: storage full), for
/// the Library's banner. Set by a scan that could not store some artwork;
/// cleared by a full scan that stored it all ("Try again"). Kept in memory
/// only: after a restart the banner shows again when a scan meets the same
/// problem.

@ProviderFor(ArtworkNotStored)
final artworkNotStoredProvider = ArtworkNotStoredProvider._();

/// Whether album artwork could not be stored (WI-052: storage full), for
/// the Library's banner. Set by a scan that could not store some artwork;
/// cleared by a full scan that stored it all ("Try again"). Kept in memory
/// only: after a restart the banner shows again when a scan meets the same
/// problem.
final class ArtworkNotStoredProvider
    extends $NotifierProvider<ArtworkNotStored, bool> {
  /// Whether album artwork could not be stored (WI-052: storage full), for
  /// the Library's banner. Set by a scan that could not store some artwork;
  /// cleared by a full scan that stored it all ("Try again"). Kept in memory
  /// only: after a restart the banner shows again when a scan meets the same
  /// problem.
  ArtworkNotStoredProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'artworkNotStoredProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$artworkNotStoredHash();

  @$internal
  @override
  ArtworkNotStored create() => ArtworkNotStored();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$artworkNotStoredHash() => r'439a1ba7c3ababaf5e6f44d5f044ab15263cbc73';

/// Whether album artwork could not be stored (WI-052: storage full), for
/// the Library's banner. Set by a scan that could not store some artwork;
/// cleared by a full scan that stored it all ("Try again"). Kept in memory
/// only: after a restart the banner shows again when a scan meets the same
/// problem.

abstract class _$ArtworkNotStored extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
