// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spectrum_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(spectrumSource)
final spectrumSourceProvider = SpectrumSourceProvider._();

final class SpectrumSourceProvider
    extends $FunctionalProvider<SpectrumSource, SpectrumSource, SpectrumSource>
    with $Provider<SpectrumSource> {
  SpectrumSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spectrumSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spectrumSourceHash();

  @$internal
  @override
  $ProviderElement<SpectrumSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SpectrumSource create(Ref ref) {
    return spectrumSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpectrumSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpectrumSource>(value),
    );
  }
}

String _$spectrumSourceHash() => r'538b961ac0177f6b9d01a380d50879e4c50c1049';

@ProviderFor(spectrumCache)
final spectrumCacheProvider = SpectrumCacheProvider._();

final class SpectrumCacheProvider
    extends
        $FunctionalProvider<
          AsyncValue<SpectrumCache>,
          SpectrumCache,
          FutureOr<SpectrumCache>
        >
    with $FutureModifier<SpectrumCache>, $FutureProvider<SpectrumCache> {
  SpectrumCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spectrumCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spectrumCacheHash();

  @$internal
  @override
  $FutureProviderElement<SpectrumCache> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SpectrumCache> create(Ref ref) {
    return spectrumCache(ref);
  }
}

String _$spectrumCacheHash() => r'903852ba2ba38339545d9a2fa923bd9c244db7ec';

@ProviderFor(spectrumScheduler)
final spectrumSchedulerProvider = SpectrumSchedulerProvider._();

final class SpectrumSchedulerProvider
    extends
        $FunctionalProvider<
          SpectrumScheduler,
          SpectrumScheduler,
          SpectrumScheduler
        >
    with $Provider<SpectrumScheduler> {
  SpectrumSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spectrumSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spectrumSchedulerHash();

  @$internal
  @override
  $ProviderElement<SpectrumScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpectrumScheduler create(Ref ref) {
    return spectrumScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpectrumScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpectrumScheduler>(value),
    );
  }
}

String _$spectrumSchedulerHash() => r'c9358ed4fb82f05d819ae939eb1c24a6c57221cc';

/// The songs whose spectra are wanted, first first: the playing one, then
/// the one that plays next.

@ProviderFor(spectrumWantedIds)
final spectrumWantedIdsProvider = SpectrumWantedIdsProvider._();

/// The songs whose spectra are wanted, first first: the playing one, then
/// the one that plays next.

final class SpectrumWantedIdsProvider
    extends $FunctionalProvider<List<MediaId>, List<MediaId>, List<MediaId>>
    with $Provider<List<MediaId>> {
  /// The songs whose spectra are wanted, first first: the playing one, then
  /// the one that plays next.
  SpectrumWantedIdsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spectrumWantedIdsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spectrumWantedIdsHash();

  @$internal
  @override
  $ProviderElement<List<MediaId>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<MediaId> create(Ref ref) {
    return spectrumWantedIds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MediaId> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MediaId>>(value),
    );
  }
}

String _$spectrumWantedIdsHash() => r'e674b332246148634728f9a5898883cb690f3bda';

/// Keeps [spectrumWantedIdsProvider]'s spectra being made while watched:
/// a skipped song's is cancelled, the new one's starts; when nothing
/// watches it any more, everything stops.

@ProviderFor(SpectrumScheduling)
final spectrumSchedulingProvider = SpectrumSchedulingProvider._();

/// Keeps [spectrumWantedIdsProvider]'s spectra being made while watched:
/// a skipped song's is cancelled, the new one's starts; when nothing
/// watches it any more, everything stops.
final class SpectrumSchedulingProvider
    extends $NotifierProvider<SpectrumScheduling, List<MediaId>> {
  /// Keeps [spectrumWantedIdsProvider]'s spectra being made while watched:
  /// a skipped song's is cancelled, the new one's starts; when nothing
  /// watches it any more, everything stops.
  SpectrumSchedulingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spectrumSchedulingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spectrumSchedulingHash();

  @$internal
  @override
  SpectrumScheduling create() => SpectrumScheduling();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MediaId> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MediaId>>(value),
    );
  }
}

String _$spectrumSchedulingHash() =>
    r'17e1cb0e7dc1765bfd2b12eb913d46ccfb0e4ce0';

/// Keeps [spectrumWantedIdsProvider]'s spectra being made while watched:
/// a skipped song's is cancelled, the new one's starts; when nothing
/// watches it any more, everything stops.

abstract class _$SpectrumScheduling extends $Notifier<List<MediaId>> {
  List<MediaId> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<MediaId>, List<MediaId>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<MediaId>, List<MediaId>>,
              List<MediaId>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// [trackId]'s spectrum: from the cache, else once made (the playing and
/// the next song). Null when it cannot be made or the song is neither
/// playing nor next (the visualizer shows the waveform meanwhile,
/// ADR-011).

@ProviderFor(trackSpectrum)
final trackSpectrumProvider = TrackSpectrumFamily._();

/// [trackId]'s spectrum: from the cache, else once made (the playing and
/// the next song). Null when it cannot be made or the song is neither
/// playing nor next (the visualizer shows the waveform meanwhile,
/// ADR-011).

final class TrackSpectrumProvider
    extends
        $FunctionalProvider<
          AsyncValue<Spectrum?>,
          Spectrum?,
          FutureOr<Spectrum?>
        >
    with $FutureModifier<Spectrum?>, $FutureProvider<Spectrum?> {
  /// [trackId]'s spectrum: from the cache, else once made (the playing and
  /// the next song). Null when it cannot be made or the song is neither
  /// playing nor next (the visualizer shows the waveform meanwhile,
  /// ADR-011).
  TrackSpectrumProvider._({
    required TrackSpectrumFamily super.from,
    required MediaId super.argument,
  }) : super(
         retry: null,
         name: r'trackSpectrumProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackSpectrumHash();

  @override
  String toString() {
    return r'trackSpectrumProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Spectrum?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Spectrum?> create(Ref ref) {
    final argument = this.argument as MediaId;
    return trackSpectrum(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TrackSpectrumProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackSpectrumHash() => r'5a1d29809c8f665b2461faf67d7faa3304243d4c';

/// [trackId]'s spectrum: from the cache, else once made (the playing and
/// the next song). Null when it cannot be made or the song is neither
/// playing nor next (the visualizer shows the waveform meanwhile,
/// ADR-011).

final class TrackSpectrumFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Spectrum?>, MediaId> {
  TrackSpectrumFamily._()
    : super(
        retry: null,
        name: r'trackSpectrumProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// [trackId]'s spectrum: from the cache, else once made (the playing and
  /// the next song). Null when it cannot be made or the song is neither
  /// playing nor next (the visualizer shows the waveform meanwhile,
  /// ADR-011).

  TrackSpectrumProvider call(MediaId trackId) =>
      TrackSpectrumProvider._(argument: trackId, from: this);

  @override
  String toString() => r'trackSpectrumProvider';
}
