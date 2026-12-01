// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'track_lyrics.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(trackLyricsReader)
final trackLyricsReaderProvider = TrackLyricsReaderProvider._();

final class TrackLyricsReaderProvider
    extends
        $FunctionalProvider<
          TrackLyricsReader,
          TrackLyricsReader,
          TrackLyricsReader
        >
    with $Provider<TrackLyricsReader> {
  TrackLyricsReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackLyricsReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackLyricsReaderHash();

  @$internal
  @override
  $ProviderElement<TrackLyricsReader> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TrackLyricsReader create(Ref ref) {
    return trackLyricsReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrackLyricsReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrackLyricsReader>(value),
    );
  }
}

String _$trackLyricsReaderHash() => r'62f869f32df4e2ba54c82886a76554b137f496a3';

/// [trackId]'s lyrics (read once per track while listened to).

@ProviderFor(trackLyrics)
final trackLyricsProvider = TrackLyricsFamily._();

/// [trackId]'s lyrics (read once per track while listened to).

final class TrackLyricsProvider
    extends
        $FunctionalProvider<
          AsyncValue<TrackLyrics>,
          TrackLyrics,
          FutureOr<TrackLyrics>
        >
    with $FutureModifier<TrackLyrics>, $FutureProvider<TrackLyrics> {
  /// [trackId]'s lyrics (read once per track while listened to).
  TrackLyricsProvider._({
    required TrackLyricsFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'trackLyricsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackLyricsHash();

  @override
  String toString() {
    return r'trackLyricsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<TrackLyrics> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TrackLyrics> create(Ref ref) {
    final argument = this.argument as MediaId;
    return trackLyrics(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TrackLyricsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackLyricsHash() => r'ef89a3d7ca60de4a6dab42e19a56456c6054bc22';

/// [trackId]'s lyrics (read once per track while listened to).

final class TrackLyricsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<TrackLyrics>, MediaId> {
  TrackLyricsFamily._()
    : super(
        retry: null,
        name: r'trackLyricsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// [trackId]'s lyrics (read once per track while listened to).

  TrackLyricsProvider call(MediaId trackId) =>
      TrackLyricsProvider._(argument: trackId, from: this);

  @override
  String toString() => r'trackLyricsProvider';
}
