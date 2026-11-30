// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audio_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's audio handler (ADR-006, WI-024): started once before the first
/// frame (`startOffbeatAudio` in `main.dart`), which overrides this provider
/// with it. Tests override it with a handler on fakes.

@ProviderFor(audioHandler)
final audioHandlerProvider = AudioHandlerProvider._();

/// The app's audio handler (ADR-006, WI-024): started once before the first
/// frame (`startOffbeatAudio` in `main.dart`), which overrides this provider
/// with it. Tests override it with a handler on fakes.

final class AudioHandlerProvider
    extends
        $FunctionalProvider<
          OffbeatAudioHandler,
          OffbeatAudioHandler,
          OffbeatAudioHandler
        >
    with $Provider<OffbeatAudioHandler> {
  /// The app's audio handler (ADR-006, WI-024): started once before the first
  /// frame (`startOffbeatAudio` in `main.dart`), which overrides this provider
  /// with it. Tests override it with a handler on fakes.
  AudioHandlerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'audioHandlerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$audioHandlerHash();

  @$internal
  @override
  $ProviderElement<OffbeatAudioHandler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OffbeatAudioHandler create(Ref ref) {
    return audioHandler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OffbeatAudioHandler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OffbeatAudioHandler>(value),
    );
  }
}

String _$audioHandlerHash() => r'06ea3d76ba383b4d65d415aaf83ca569be16ab2f';
