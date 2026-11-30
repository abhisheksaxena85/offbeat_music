// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accent_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The accent engine (WI-016): one for the app, so its per-album cache is
/// shared.

@ProviderFor(accentEngine)
final accentEngineProvider = AccentEngineProvider._();

/// The accent engine (WI-016): one for the app, so its per-album cache is
/// shared.

final class AccentEngineProvider
    extends $FunctionalProvider<AccentEngine, AccentEngine, AccentEngine>
    with $Provider<AccentEngine> {
  /// The accent engine (WI-016): one for the app, so its per-album cache is
  /// shared.
  AccentEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accentEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accentEngineHash();

  @$internal
  @override
  $ProviderElement<AccentEngine> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccentEngine create(Ref ref) {
    return accentEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccentEngine value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccentEngine>(value),
    );
  }
}

String _$accentEngineHash() => r'4c4854b0040ce71dede2c16ca48c9f51fd522275';

@ProviderFor(artworkReader)
final artworkReaderProvider = ArtworkReaderProvider._();

final class ArtworkReaderProvider
    extends $FunctionalProvider<ArtworkReader, ArtworkReader, ArtworkReader>
    with $Provider<ArtworkReader> {
  ArtworkReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'artworkReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$artworkReaderHash();

  @$internal
  @override
  $ProviderElement<ArtworkReader> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ArtworkReader create(Ref ref) {
    return artworkReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ArtworkReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ArtworkReader>(value),
    );
  }
}

String _$artworkReaderHash() => r'dbd46af8c6f9dbe6ee714b92aed7b2b7dd2caa0c';

/// The accent palette of the current track's artwork (WI-016, ADR-007,
/// `design-direction.md` §2.2).
///
/// - Follows the current track; moving to another track with the same
///   artwork (the same album) does not even rebuild it.
/// - Cached per album in [accentEngineProvider] (by
///   `OffbeatMediaItems.artworkOf`): an album's artwork file is read and its
///   palette computed once; coming back to the album reuses it.
/// - Nothing playing, no artwork, or grey artwork: [AccentPalette.fallback]
///   (Brass). Artwork that cannot be read gives the fallback too, without
///   caching it (the file may appear after a scan).
/// - While the next palette is computed, the provider keeps the previous
///   one as its value (`AsyncValue.value`), so the accent cross-fades from
///   it (`AnimatedAccent`); read it as `.value ?? AccentPalette.fallback`.
///
/// The "One fixed colour" setting (S-61) is applied where the theme is
/// built, not here.

@ProviderFor(accentPalette)
final accentPaletteProvider = AccentPaletteProvider._();

/// The accent palette of the current track's artwork (WI-016, ADR-007,
/// `design-direction.md` §2.2).
///
/// - Follows the current track; moving to another track with the same
///   artwork (the same album) does not even rebuild it.
/// - Cached per album in [accentEngineProvider] (by
///   `OffbeatMediaItems.artworkOf`): an album's artwork file is read and its
///   palette computed once; coming back to the album reuses it.
/// - Nothing playing, no artwork, or grey artwork: [AccentPalette.fallback]
///   (Brass). Artwork that cannot be read gives the fallback too, without
///   caching it (the file may appear after a scan).
/// - While the next palette is computed, the provider keeps the previous
///   one as its value (`AsyncValue.value`), so the accent cross-fades from
///   it (`AnimatedAccent`); read it as `.value ?? AccentPalette.fallback`.
///
/// The "One fixed colour" setting (S-61) is applied where the theme is
/// built, not here.

final class AccentPaletteProvider
    extends
        $FunctionalProvider<
          AsyncValue<AccentPalette>,
          AccentPalette,
          FutureOr<AccentPalette>
        >
    with $FutureModifier<AccentPalette>, $FutureProvider<AccentPalette> {
  /// The accent palette of the current track's artwork (WI-016, ADR-007,
  /// `design-direction.md` §2.2).
  ///
  /// - Follows the current track; moving to another track with the same
  ///   artwork (the same album) does not even rebuild it.
  /// - Cached per album in [accentEngineProvider] (by
  ///   `OffbeatMediaItems.artworkOf`): an album's artwork file is read and its
  ///   palette computed once; coming back to the album reuses it.
  /// - Nothing playing, no artwork, or grey artwork: [AccentPalette.fallback]
  ///   (Brass). Artwork that cannot be read gives the fallback too, without
  ///   caching it (the file may appear after a scan).
  /// - While the next palette is computed, the provider keeps the previous
  ///   one as its value (`AsyncValue.value`), so the accent cross-fades from
  ///   it (`AnimatedAccent`); read it as `.value ?? AccentPalette.fallback`.
  ///
  /// The "One fixed colour" setting (S-61) is applied where the theme is
  /// built, not here.
  AccentPaletteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accentPaletteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accentPaletteHash();

  @$internal
  @override
  $FutureProviderElement<AccentPalette> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AccentPalette> create(Ref ref) {
    return accentPalette(ref);
  }
}

String _$accentPaletteHash() => r'852845f8b16eca9360dbd3401c81de5a1b9bf9fb';
