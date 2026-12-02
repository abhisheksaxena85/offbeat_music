// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'genre_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The genre or mood [genreId] (as the route carries it), null when it is
/// not in the library (a genre no song is tagged with any more, or an
/// unknown mood). A mood whose genres the library lacks is shown empty.

@ProviderFor(GenreController)
final genreControllerProvider = GenreControllerFamily._();

/// The genre or mood [genreId] (as the route carries it), null when it is
/// not in the library (a genre no song is tagged with any more, or an
/// unknown mood). A mood whose genres the library lacks is shown empty.
final class GenreControllerProvider
    extends $AsyncNotifierProvider<GenreController, GenreContent?> {
  /// The genre or mood [genreId] (as the route carries it), null when it is
  /// not in the library (a genre no song is tagged with any more, or an
  /// unknown mood). A mood whose genres the library lacks is shown empty.
  GenreControllerProvider._({
    required GenreControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'genreControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreControllerHash();

  @override
  String toString() {
    return r'genreControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  GenreController create() => GenreController();

  @override
  bool operator ==(Object other) {
    return other is GenreControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreControllerHash() => r'9b8fb4fb91c49a32120292b24fc4f76381230de4';

/// The genre or mood [genreId] (as the route carries it), null when it is
/// not in the library (a genre no song is tagged with any more, or an
/// unknown mood). A mood whose genres the library lacks is shown empty.

final class GenreControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          GenreController,
          AsyncValue<GenreContent?>,
          GenreContent?,
          FutureOr<GenreContent?>,
          String
        > {
  GenreControllerFamily._()
    : super(
        retry: null,
        name: r'genreControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The genre or mood [genreId] (as the route carries it), null when it is
  /// not in the library (a genre no song is tagged with any more, or an
  /// unknown mood). A mood whose genres the library lacks is shown empty.

  GenreControllerProvider call(String genreId) =>
      GenreControllerProvider._(argument: genreId, from: this);

  @override
  String toString() => r'genreControllerProvider';
}

/// The genre or mood [genreId] (as the route carries it), null when it is
/// not in the library (a genre no song is tagged with any more, or an
/// unknown mood). A mood whose genres the library lacks is shown empty.

abstract class _$GenreController extends $AsyncNotifier<GenreContent?> {
  late final _$args = ref.$arg as String;
  String get genreId => _$args;

  FutureOr<GenreContent?> build(String genreId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<GenreContent?>, GenreContent?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<GenreContent?>, GenreContent?>,
              AsyncValue<GenreContent?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The genre's colour (S-23 "header with genre colour"): the palette of
/// [albumId]'s artwork (the genre's newest album), computed and cached as
/// the playing track's (WI-016). Null when the album has no artwork or grey
/// artwork, or when "One fixed colour" is chosen (S-61): the page then
/// keeps the app's glow.

@ProviderFor(genreGlow)
final genreGlowProvider = GenreGlowFamily._();

/// The genre's colour (S-23 "header with genre colour"): the palette of
/// [albumId]'s artwork (the genre's newest album), computed and cached as
/// the playing track's (WI-016). Null when the album has no artwork or grey
/// artwork, or when "One fixed colour" is chosen (S-61): the page then
/// keeps the app's glow.

final class GenreGlowProvider
    extends
        $FunctionalProvider<
          AsyncValue<AccentPalette?>,
          AccentPalette?,
          FutureOr<AccentPalette?>
        >
    with $FutureModifier<AccentPalette?>, $FutureProvider<AccentPalette?> {
  /// The genre's colour (S-23 "header with genre colour"): the palette of
  /// [albumId]'s artwork (the genre's newest album), computed and cached as
  /// the playing track's (WI-016). Null when the album has no artwork or grey
  /// artwork, or when "One fixed colour" is chosen (S-61): the page then
  /// keeps the app's glow.
  GenreGlowProvider._({
    required GenreGlowFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'genreGlowProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$genreGlowHash();

  @override
  String toString() {
    return r'genreGlowProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<AccentPalette?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AccentPalette?> create(Ref ref) {
    final argument = this.argument as MediaId;
    return genreGlow(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GenreGlowProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$genreGlowHash() => r'91a8d7f8019b57b53a90d975a424972427d15deb';

/// The genre's colour (S-23 "header with genre colour"): the palette of
/// [albumId]'s artwork (the genre's newest album), computed and cached as
/// the playing track's (WI-016). Null when the album has no artwork or grey
/// artwork, or when "One fixed colour" is chosen (S-61): the page then
/// keeps the app's glow.

final class GenreGlowFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<AccentPalette?>, MediaId> {
  GenreGlowFamily._()
    : super(
        retry: null,
        name: r'genreGlowProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The genre's colour (S-23 "header with genre colour"): the palette of
  /// [albumId]'s artwork (the genre's newest album), computed and cached as
  /// the playing track's (WI-016). Null when the album has no artwork or grey
  /// artwork, or when "One fixed colour" is chosen (S-61): the page then
  /// keeps the app's glow.

  GenreGlowProvider call(MediaId albumId) =>
      GenreGlowProvider._(argument: albumId, from: this);

  @override
  String toString() => r'genreGlowProvider';
}
