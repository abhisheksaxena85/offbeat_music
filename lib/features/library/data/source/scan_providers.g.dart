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
/// "Scan for new music"), whoever started it.

@ProviderFor(libraryScanner)
final libraryScannerProvider = LibraryScannerProvider._();

/// The app's one library scanner (one scan at a time; a second listener
/// while a scan runs gets a `StateError`). Every scan that reads the music
/// stores when it finished (`lastScanAtSettingProvider`, WI-039: Settings'
/// "Scan for new music"), whoever started it.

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
  /// "Scan for new music"), whoever started it.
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

String _$libraryScannerHash() => r'7b93373b49fd9c0132234e98ff12d1f4d191b81e';
