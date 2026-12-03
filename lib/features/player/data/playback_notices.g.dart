// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playback_notices.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The notices about songs the player skipped or could not play (WI-052),
/// from the app's audio handler. The shells show them above the dock.

@ProviderFor(playbackNotices)
final playbackNoticesProvider = PlaybackNoticesProvider._();

/// The notices about songs the player skipped or could not play (WI-052),
/// from the app's audio handler. The shells show them above the dock.

final class PlaybackNoticesProvider
    extends
        $FunctionalProvider<
          AsyncValue<PlaybackNotice>,
          PlaybackNotice,
          Stream<PlaybackNotice>
        >
    with $FutureModifier<PlaybackNotice>, $StreamProvider<PlaybackNotice> {
  /// The notices about songs the player skipped or could not play (WI-052),
  /// from the app's audio handler. The shells show them above the dock.
  PlaybackNoticesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackNoticesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackNoticesHash();

  @$internal
  @override
  $StreamProviderElement<PlaybackNotice> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<PlaybackNotice> create(Ref ref) {
    return playbackNotices(ref);
  }
}

String _$playbackNoticesHash() => r'1d01e0acec8a0bd2f203f212b38a0a95db20cf66';
