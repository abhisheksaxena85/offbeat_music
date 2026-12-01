// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audio_output_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(audioOutputsSource)
final audioOutputsSourceProvider = AudioOutputsSourceProvider._();

final class AudioOutputsSourceProvider
    extends
        $FunctionalProvider<
          AudioOutputsSource,
          AudioOutputsSource,
          AudioOutputsSource
        >
    with $Provider<AudioOutputsSource> {
  AudioOutputsSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'audioOutputsSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$audioOutputsSourceHash();

  @$internal
  @override
  $ProviderElement<AudioOutputsSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AudioOutputsSource create(Ref ref) {
    return audioOutputsSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AudioOutputsSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AudioOutputsSource>(value),
    );
  }
}

String _$audioOutputsSourceHash() =>
    r'40520440563b729e8fe7c19387a9c7f844d55477';

/// Where music plays now ([AudioOutput.choose] among the connected
/// outputs); the speaker until the first reading.

@ProviderFor(currentAudioOutput)
final currentAudioOutputProvider = CurrentAudioOutputProvider._();

/// Where music plays now ([AudioOutput.choose] among the connected
/// outputs); the speaker until the first reading.

final class CurrentAudioOutputProvider
    extends
        $FunctionalProvider<
          AsyncValue<AudioOutput>,
          AudioOutput,
          Stream<AudioOutput>
        >
    with $FutureModifier<AudioOutput>, $StreamProvider<AudioOutput> {
  /// Where music plays now ([AudioOutput.choose] among the connected
  /// outputs); the speaker until the first reading.
  CurrentAudioOutputProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentAudioOutputProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentAudioOutputHash();

  @$internal
  @override
  $StreamProviderElement<AudioOutput> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<AudioOutput> create(Ref ref) {
    return currentAudioOutput(ref);
  }
}

String _$currentAudioOutputHash() =>
    r'd2582911a527594874636dc63c146a6a1e3c9336';
