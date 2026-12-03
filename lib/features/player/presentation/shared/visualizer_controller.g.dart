// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'visualizer_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The playing track's spectrum while the visualizer is open; null until
/// made, when it cannot be, or when nothing plays. Watching it keeps the
/// scheduler going for the playing and the next song (WI-059).

@ProviderFor(visualizerSpectrum)
final visualizerSpectrumProvider = VisualizerSpectrumProvider._();

/// The playing track's spectrum while the visualizer is open; null until
/// made, when it cannot be, or when nothing plays. Watching it keeps the
/// scheduler going for the playing and the next song (WI-059).

final class VisualizerSpectrumProvider
    extends $FunctionalProvider<Spectrum?, Spectrum?, Spectrum?>
    with $Provider<Spectrum?> {
  /// The playing track's spectrum while the visualizer is open; null until
  /// made, when it cannot be, or when nothing plays. Watching it keeps the
  /// scheduler going for the playing and the next song (WI-059).
  VisualizerSpectrumProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visualizerSpectrumProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visualizerSpectrumHash();

  @$internal
  @override
  $ProviderElement<Spectrum?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Spectrum? create(Ref ref) {
    return visualizerSpectrum(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Spectrum? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Spectrum?>(value),
    );
  }
}

String _$visualizerSpectrumHash() =>
    r'd0797af20f4fdc4be032de765629020508ac01e9';

/// The visualizer's feed for the playing track ([VisualizerFeed.none] when
/// nothing plays).

@ProviderFor(visualizerFeed)
final visualizerFeedProvider = VisualizerFeedProvider._();

/// The visualizer's feed for the playing track ([VisualizerFeed.none] when
/// nothing plays).

final class VisualizerFeedProvider
    extends $FunctionalProvider<VisualizerFeed, VisualizerFeed, VisualizerFeed>
    with $Provider<VisualizerFeed> {
  /// The visualizer's feed for the playing track ([VisualizerFeed.none] when
  /// nothing plays).
  VisualizerFeedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visualizerFeedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visualizerFeedHash();

  @$internal
  @override
  $ProviderElement<VisualizerFeed> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  VisualizerFeed create(Ref ref) {
    return visualizerFeed(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VisualizerFeed value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VisualizerFeed>(value),
    );
  }
}

String _$visualizerFeedHash() => r'398c14db392d6b6737e53985c6568343f61ace6a';
