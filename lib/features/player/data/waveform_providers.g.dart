// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'waveform_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(waveformSource)
final waveformSourceProvider = WaveformSourceProvider._();

final class WaveformSourceProvider
    extends $FunctionalProvider<WaveformSource, WaveformSource, WaveformSource>
    with $Provider<WaveformSource> {
  WaveformSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waveformSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waveformSourceHash();

  @$internal
  @override
  $ProviderElement<WaveformSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WaveformSource create(Ref ref) {
    return waveformSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WaveformSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WaveformSource>(value),
    );
  }
}

String _$waveformSourceHash() => r'4a1d7af5599b71a73216e52e8a2b821377493597';

@ProviderFor(waveformCache)
final waveformCacheProvider = WaveformCacheProvider._();

final class WaveformCacheProvider
    extends
        $FunctionalProvider<
          AsyncValue<WaveformCache>,
          WaveformCache,
          FutureOr<WaveformCache>
        >
    with $FutureModifier<WaveformCache>, $FutureProvider<WaveformCache> {
  WaveformCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waveformCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waveformCacheHash();

  @$internal
  @override
  $FutureProviderElement<WaveformCache> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<WaveformCache> create(Ref ref) {
    return waveformCache(ref);
  }
}

String _$waveformCacheHash() => r'ae06e17f9ddb5e44c884f3a2428623f3a5972e63';

/// [trackId]'s waveform, [Waveforms.levelCount] levels scaled so the
/// loudest is 1: from the cache while the track's file is unchanged, else
/// made from the file (and then cached in the background). Null when the library does not have
/// the track or it cannot be decoded (the plain bar stays).

@ProviderFor(trackWaveform)
final trackWaveformProvider = TrackWaveformFamily._();

/// [trackId]'s waveform, [Waveforms.levelCount] levels scaled so the
/// loudest is 1: from the cache while the track's file is unchanged, else
/// made from the file (and then cached in the background). Null when the library does not have
/// the track or it cannot be decoded (the plain bar stays).

final class TrackWaveformProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<double>?>,
          List<double>?,
          FutureOr<List<double>?>
        >
    with $FutureModifier<List<double>?>, $FutureProvider<List<double>?> {
  /// [trackId]'s waveform, [Waveforms.levelCount] levels scaled so the
  /// loudest is 1: from the cache while the track's file is unchanged, else
  /// made from the file (and then cached in the background). Null when the library does not have
  /// the track or it cannot be decoded (the plain bar stays).
  TrackWaveformProvider._({
    required TrackWaveformFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'trackWaveformProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackWaveformHash();

  @override
  String toString() {
    return r'trackWaveformProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<double>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<double>?> create(Ref ref) {
    final argument = this.argument as MediaId;
    return trackWaveform(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TrackWaveformProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackWaveformHash() => r'8cee979ef92d41fe5f43947ecf7b639a3ada6793';

/// [trackId]'s waveform, [Waveforms.levelCount] levels scaled so the
/// loudest is 1: from the cache while the track's file is unchanged, else
/// made from the file (and then cached in the background). Null when the library does not have
/// the track or it cannot be decoded (the plain bar stays).

final class TrackWaveformFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<double>?>, MediaId> {
  TrackWaveformFamily._()
    : super(
        retry: null,
        name: r'trackWaveformProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// [trackId]'s waveform, [Waveforms.levelCount] levels scaled so the
  /// loudest is 1: from the cache while the track's file is unchanged, else
  /// made from the file (and then cached in the background). Null when the library does not have
  /// the track or it cannot be decoded (the plain bar stays).

  TrackWaveformProvider call(MediaId trackId) =>
      TrackWaveformProvider._(argument: trackId, from: this);

  @override
  String toString() => r'trackWaveformProvider';
}
