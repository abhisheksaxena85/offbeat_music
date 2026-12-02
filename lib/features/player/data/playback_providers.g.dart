// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playback_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The handler's [PlaybackState] as it is published (every engine change).
/// Screens use the providers derived from it instead.

@ProviderFor(HandlerPlaybackState)
final handlerPlaybackStateProvider = HandlerPlaybackStateProvider._();

/// The handler's [PlaybackState] as it is published (every engine change).
/// Screens use the providers derived from it instead.
final class HandlerPlaybackStateProvider
    extends $NotifierProvider<HandlerPlaybackState, PlaybackState> {
  /// The handler's [PlaybackState] as it is published (every engine change).
  /// Screens use the providers derived from it instead.
  HandlerPlaybackStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'handlerPlaybackStateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$handlerPlaybackStateHash();

  @$internal
  @override
  HandlerPlaybackState create() => HandlerPlaybackState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackState>(value),
    );
  }
}

String _$handlerPlaybackStateHash() =>
    r'b2af84a2b686b033536730776b646bedf809bc15';

/// The handler's [PlaybackState] as it is published (every engine change).
/// Screens use the providers derived from it instead.

abstract class _$HandlerPlaybackState extends $Notifier<PlaybackState> {
  PlaybackState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlaybackState, PlaybackState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlaybackState, PlaybackState>,
              PlaybackState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The handler's queue (playable items only, queue order).

@ProviderFor(HandlerQueue)
final handlerQueueProvider = HandlerQueueProvider._();

/// The handler's queue (playable items only, queue order).
final class HandlerQueueProvider
    extends $NotifierProvider<HandlerQueue, List<MediaItem>> {
  /// The handler's queue (playable items only, queue order).
  HandlerQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'handlerQueueProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$handlerQueueHash();

  @$internal
  @override
  HandlerQueue create() => HandlerQueue();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MediaItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MediaItem>>(value),
    );
  }
}

String _$handlerQueueHash() => r'aaf17c30b48e394657767b651019d7e7d8712373';

/// The handler's queue (playable items only, queue order).

abstract class _$HandlerQueue extends $Notifier<List<MediaItem>> {
  List<MediaItem> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<MediaItem>, List<MediaItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<MediaItem>, List<MediaItem>>,
              List<MediaItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The current queue item, or null when nothing is loaded. Moving between
/// two entries of the same track does not notify (the handler sends no new
/// item: `MediaItem ==` compares ids); the same song sent again with new
/// tags does (WI-046).

@ProviderFor(CurrentTrack)
final currentTrackProvider = CurrentTrackProvider._();

/// The current queue item, or null when nothing is loaded. Moving between
/// two entries of the same track does not notify (the handler sends no new
/// item: `MediaItem ==` compares ids); the same song sent again with new
/// tags does (WI-046).
final class CurrentTrackProvider
    extends $NotifierProvider<CurrentTrack, MediaItem?> {
  /// The current queue item, or null when nothing is loaded. Moving between
  /// two entries of the same track does not notify (the handler sends no new
  /// item: `MediaItem ==` compares ids); the same song sent again with new
  /// tags does (WI-046).
  CurrentTrackProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentTrackProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentTrackHash();

  @$internal
  @override
  CurrentTrack create() => CurrentTrack();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MediaItem? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MediaItem?>(value),
    );
  }
}

String _$currentTrackHash() => r'474494ae18d31479b79654d3101142d57ec294d4';

/// The current queue item, or null when nothing is loaded. Moving between
/// two entries of the same track does not notify (the handler sends no new
/// item: `MediaItem ==` compares ids); the same song sent again with new
/// tags does (WI-046).

abstract class _$CurrentTrack extends $Notifier<MediaItem?> {
  MediaItem? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MediaItem?, MediaItem?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MediaItem?, MediaItem?>,
              MediaItem?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Playing or paused, and where the player is ([PlaybackStatus]).

@ProviderFor(playbackStatus)
final playbackStatusProvider = PlaybackStatusProvider._();

/// Playing or paused, and where the player is ([PlaybackStatus]).

final class PlaybackStatusProvider
    extends $FunctionalProvider<PlaybackStatus, PlaybackStatus, PlaybackStatus>
    with $Provider<PlaybackStatus> {
  /// Playing or paused, and where the player is ([PlaybackStatus]).
  PlaybackStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackStatusHash();

  @$internal
  @override
  $ProviderElement<PlaybackStatus> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaybackStatus create(Ref ref) {
    return playbackStatus(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackStatus>(value),
    );
  }
}

String _$playbackStatusHash() => r'32cc4d06f7eedba37b0e45fdd9e8fd6ece35d749';

/// Whether shuffle is on.

@ProviderFor(shuffleEnabled)
final shuffleEnabledProvider = ShuffleEnabledProvider._();

/// Whether shuffle is on.

final class ShuffleEnabledProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether shuffle is on.
  ShuffleEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shuffleEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shuffleEnabledHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return shuffleEnabled(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$shuffleEnabledHash() => r'18ce56f2de5e1fa902a92c3777cc3e5c6a9966da';

/// Repeat off, all or one.

@ProviderFor(repeatMode)
final repeatModeProvider = RepeatModeProvider._();

/// Repeat off, all or one.

final class RepeatModeProvider
    extends $FunctionalProvider<RepeatMode, RepeatMode, RepeatMode>
    with $Provider<RepeatMode> {
  /// Repeat off, all or one.
  RepeatModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'repeatModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$repeatModeHash();

  @$internal
  @override
  $ProviderElement<RepeatMode> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RepeatMode create(Ref ref) {
    return repeatMode(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RepeatMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RepeatMode>(value),
    );
  }
}

String _$repeatModeHash() => r'b6a7218d1c441bde9c813dbd3bee7dadb9ba94ea';

/// The queue, the current item and the play order ([PlayQueue]).
///
/// Read again on every handler state (not only when the index or a mode
/// changes): the play order is the handler's, which it publishes with the
/// state that follows a new queue.

@ProviderFor(playQueue)
final playQueueProvider = PlayQueueProvider._();

/// The queue, the current item and the play order ([PlayQueue]).
///
/// Read again on every handler state (not only when the index or a mode
/// changes): the play order is the handler's, which it publishes with the
/// state that follows a new queue.

final class PlayQueueProvider
    extends $FunctionalProvider<PlayQueue, PlayQueue, PlayQueue>
    with $Provider<PlayQueue> {
  /// The queue, the current item and the play order ([PlayQueue]).
  ///
  /// Read again on every handler state (not only when the index or a mode
  /// changes): the play order is the handler's, which it publishes with the
  /// state that follows a new queue.
  PlayQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playQueueProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playQueueHash();

  @$internal
  @override
  $ProviderElement<PlayQueue> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayQueue create(Ref ref) {
    return playQueue(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayQueue value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayQueue>(value),
    );
  }
}

String _$playQueueHash() => r'9cf3a3eb55748481d8aaf9b75ac217e4ba811abb';

/// What plays after the current item, in play order (with repeat all, the
/// items before it follow): Simple's "Up next" line and the Up Next list.

@ProviderFor(upNext)
final upNextProvider = UpNextProvider._();

/// What plays after the current item, in play order (with repeat all, the
/// items before it follow): Simple's "Up next" line and the Up Next list.

final class UpNextProvider
    extends
        $FunctionalProvider<
          List<QueueEntry>,
          List<QueueEntry>,
          List<QueueEntry>
        >
    with $Provider<List<QueueEntry>> {
  /// What plays after the current item, in play order (with repeat all, the
  /// items before it follow): Simple's "Up next" line and the Up Next list.
  UpNextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upNextProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upNextHash();

  @$internal
  @override
  $ProviderElement<List<QueueEntry>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<QueueEntry> create(Ref ref) {
    return upNext(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<QueueEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<QueueEntry>>(value),
    );
  }
}

String _$upNextHash() => r'717bc5e8872a87c74276a949b7edefcaa3d1f222';

/// Where the queue was started from (`OffbeatAudioHandler.queueSource`,
/// WI-055): Now Playing's "Playing from" (WI-037). The handler sets it
/// before it publishes a new queue, so it is read again on each queue.

@ProviderFor(queueSource)
final queueSourceProvider = QueueSourceProvider._();

/// Where the queue was started from (`OffbeatAudioHandler.queueSource`,
/// WI-055): Now Playing's "Playing from" (WI-037). The handler sets it
/// before it publishes a new queue, so it is read again on each queue.

final class QueueSourceProvider
    extends $FunctionalProvider<PlaySource, PlaySource, PlaySource>
    with $Provider<PlaySource> {
  /// Where the queue was started from (`OffbeatAudioHandler.queueSource`,
  /// WI-055): Now Playing's "Playing from" (WI-037). The handler sets it
  /// before it publishes a new queue, so it is read again on each queue.
  QueueSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'queueSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$queueSourceHash();

  @$internal
  @override
  $ProviderElement<PlaySource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaySource create(Ref ref) {
    return queueSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaySource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaySource>(value),
    );
  }
}

String _$queueSourceHash() => r'6ec6acb4b308f8b2288c9cbd2c0f5678b32905ab';

@ProviderFor(playbackClock)
final playbackClockProvider = PlaybackClockProvider._();

final class PlaybackClockProvider
    extends $FunctionalProvider<PlaybackClock, PlaybackClock, PlaybackClock>
    with $Provider<PlaybackClock> {
  PlaybackClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackClockHash();

  @$internal
  @override
  $ProviderElement<PlaybackClock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaybackClock create(Ref ref) {
    return playbackClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackClock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackClock>(value),
    );
  }
}

String _$playbackClockHash() => r'494629377aadd8e386fbfa5652594a8c9a761560';

/// How far the current item has played ([PlaybackProgress]), for the seek
/// bar and time labels.
///
/// Throttled for the UI: while playing it moves every
/// [PlaybackProgress.uiTick] (estimated from the handler's last state and
/// the clock, as audio_service does); while paused, loading or buffering
/// it does not tick. A new handler state (a seek, a skip, a pause, a queue
/// rebuilt after a stall) shows at once. Kept only while something listens,
/// so no timer runs without a seek bar on screen.

@ProviderFor(PlaybackPosition)
final playbackPositionProvider = PlaybackPositionProvider._();

/// How far the current item has played ([PlaybackProgress]), for the seek
/// bar and time labels.
///
/// Throttled for the UI: while playing it moves every
/// [PlaybackProgress.uiTick] (estimated from the handler's last state and
/// the clock, as audio_service does); while paused, loading or buffering
/// it does not tick. A new handler state (a seek, a skip, a pause, a queue
/// rebuilt after a stall) shows at once. Kept only while something listens,
/// so no timer runs without a seek bar on screen.
final class PlaybackPositionProvider
    extends $NotifierProvider<PlaybackPosition, PlaybackProgress> {
  /// How far the current item has played ([PlaybackProgress]), for the seek
  /// bar and time labels.
  ///
  /// Throttled for the UI: while playing it moves every
  /// [PlaybackProgress.uiTick] (estimated from the handler's last state and
  /// the clock, as audio_service does); while paused, loading or buffering
  /// it does not tick. A new handler state (a seek, a skip, a pause, a queue
  /// rebuilt after a stall) shows at once. Kept only while something listens,
  /// so no timer runs without a seek bar on screen.
  PlaybackPositionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackPositionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackPositionHash();

  @$internal
  @override
  PlaybackPosition create() => PlaybackPosition();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackProgress value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackProgress>(value),
    );
  }
}

String _$playbackPositionHash() => r'243783be9477897d3c2180794223262f4a46aab9';

/// How far the current item has played ([PlaybackProgress]), for the seek
/// bar and time labels.
///
/// Throttled for the UI: while playing it moves every
/// [PlaybackProgress.uiTick] (estimated from the handler's last state and
/// the clock, as audio_service does); while paused, loading or buffering
/// it does not tick. A new handler state (a seek, a skip, a pause, a queue
/// rebuilt after a stall) shows at once. Kept only while something listens,
/// so no timer runs without a seek bar on screen.

abstract class _$PlaybackPosition extends $Notifier<PlaybackProgress> {
  PlaybackProgress build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlaybackProgress, PlaybackProgress>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlaybackProgress, PlaybackProgress>,
              PlaybackProgress,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(playerControls)
final playerControlsProvider = PlayerControlsProvider._();

final class PlayerControlsProvider
    extends $FunctionalProvider<PlayerControls, PlayerControls, PlayerControls>
    with $Provider<PlayerControls> {
  PlayerControlsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerControlsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerControlsHash();

  @$internal
  @override
  $ProviderElement<PlayerControls> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerControls create(Ref ref) {
    return playerControls(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerControls value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerControls>(value),
    );
  }
}

String _$playerControlsHash() => r'b028348532f796f8dd8f8b12e5bf6dd4132a047f';
