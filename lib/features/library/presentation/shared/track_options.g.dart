// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'track_options.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The song the sheet acts on, read from the library; null when [trackId]
/// is not a library song (any more).

@ProviderFor(trackOptionsTrack)
final trackOptionsTrackProvider = TrackOptionsTrackFamily._();

/// The song the sheet acts on, read from the library; null when [trackId]
/// is not a library song (any more).

final class TrackOptionsTrackProvider
    extends $FunctionalProvider<AsyncValue<Track?>, Track?, FutureOr<Track?>>
    with $FutureModifier<Track?>, $FutureProvider<Track?> {
  /// The song the sheet acts on, read from the library; null when [trackId]
  /// is not a library song (any more).
  TrackOptionsTrackProvider._({
    required TrackOptionsTrackFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'trackOptionsTrackProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackOptionsTrackHash();

  @override
  String toString() {
    return r'trackOptionsTrackProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Track?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Track?> create(Ref ref) {
    final argument = this.argument as String;
    return trackOptionsTrack(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TrackOptionsTrackProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackOptionsTrackHash() => r'fe3ba014d6320f1e28ecc73b07cb585f5457866e';

/// The song the sheet acts on, read from the library; null when [trackId]
/// is not a library song (any more).

final class TrackOptionsTrackFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Track?>, String> {
  TrackOptionsTrackFamily._()
    : super(
        retry: null,
        name: r'trackOptionsTrackProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The song the sheet acts on, read from the library; null when [trackId]
  /// is not a library song (any more).

  TrackOptionsTrackProvider call(String trackId) =>
      TrackOptionsTrackProvider._(argument: trackId, from: this);

  @override
  String toString() => r'trackOptionsTrackProvider';
}

/// The system share sheet (share_plus); tests replace it.

@ProviderFor(textSharer)
final textSharerProvider = TextSharerProvider._();

/// The system share sheet (share_plus); tests replace it.

final class TextSharerProvider
    extends $FunctionalProvider<TextSharer, TextSharer, TextSharer>
    with $Provider<TextSharer> {
  /// The system share sheet (share_plus); tests replace it.
  TextSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textSharerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textSharerHash();

  @$internal
  @override
  $ProviderElement<TextSharer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TextSharer create(Ref ref) {
    return textSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TextSharer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TextSharer>(value),
    );
  }
}

String _$textSharerHash() => r'faa88df5a26f5e826587c2b10f97af9234581ec8';

@ProviderFor(trackOptionsActions)
final trackOptionsActionsProvider = TrackOptionsActionsProvider._();

final class TrackOptionsActionsProvider
    extends
        $FunctionalProvider<
          TrackOptionsActions,
          TrackOptionsActions,
          TrackOptionsActions
        >
    with $Provider<TrackOptionsActions> {
  TrackOptionsActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackOptionsActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackOptionsActionsHash();

  @$internal
  @override
  $ProviderElement<TrackOptionsActions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TrackOptionsActions create(Ref ref) {
    return trackOptionsActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrackOptionsActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrackOptionsActions>(value),
    );
  }
}

String _$trackOptionsActionsHash() =>
    r'627052594af72cf12b0b6d8c43125bc1c6bcfbdc';
