// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'queue_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(playbackSessionRepository)
final playbackSessionRepositoryProvider = PlaybackSessionRepositoryProvider._();

final class PlaybackSessionRepositoryProvider
    extends
        $FunctionalProvider<
          PlaybackSessionRepository,
          PlaybackSessionRepository,
          PlaybackSessionRepository
        >
    with $Provider<PlaybackSessionRepository> {
  PlaybackSessionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackSessionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackSessionRepositoryHash();

  @$internal
  @override
  $ProviderElement<PlaybackSessionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlaybackSessionRepository create(Ref ref) {
    return playbackSessionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackSessionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackSessionRepository>(value),
    );
  }
}

String _$playbackSessionRepositoryHash() =>
    r'8cc9a998e3a84984da85e88b2d99f0b8a421c496';

@ProviderFor(savedQueueRepository)
final savedQueueRepositoryProvider = SavedQueueRepositoryProvider._();

final class SavedQueueRepositoryProvider
    extends
        $FunctionalProvider<
          SavedQueueRepository,
          SavedQueueRepository,
          SavedQueueRepository
        >
    with $Provider<SavedQueueRepository> {
  SavedQueueRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedQueueRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedQueueRepositoryHash();

  @$internal
  @override
  $ProviderElement<SavedQueueRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SavedQueueRepository create(Ref ref) {
    return savedQueueRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavedQueueRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavedQueueRepository>(value),
    );
  }
}

String _$savedQueueRepositoryHash() =>
    r'20227beb6fc47417fe80dc232bbfcf40455e09bf';

/// Studio's saved queues, newest first.

@ProviderFor(savedQueues)
final savedQueuesProvider = SavedQueuesProvider._();

/// Studio's saved queues, newest first.

final class SavedQueuesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SavedQueue>>,
          List<SavedQueue>,
          Stream<List<SavedQueue>>
        >
    with $FutureModifier<List<SavedQueue>>, $StreamProvider<List<SavedQueue>> {
  /// Studio's saved queues, newest first.
  SavedQueuesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedQueuesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedQueuesHash();

  @$internal
  @override
  $StreamProviderElement<List<SavedQueue>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<SavedQueue>> create(Ref ref) {
    return savedQueues(ref);
  }
}

String _$savedQueuesHash() => r'42672df0f4b01d6e9ecdbf24e6a53ca500c89f00';

/// Play tracks, play next, add to queue, move, remove, clear, saved queues.

@ProviderFor(queueControls)
final queueControlsProvider = QueueControlsProvider._();

/// Play tracks, play next, add to queue, move, remove, clear, saved queues.

final class QueueControlsProvider
    extends $FunctionalProvider<QueueControls, QueueControls, QueueControls>
    with $Provider<QueueControls> {
  /// Play tracks, play next, add to queue, move, remove, clear, saved queues.
  QueueControlsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'queueControlsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$queueControlsHash();

  @$internal
  @override
  $ProviderElement<QueueControls> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  QueueControls create(Ref ref) {
    return queueControls(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QueueControls value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QueueControls>(value),
    );
  }
}

String _$queueControlsHash() => r'bfc64d04fbabdcc3e9f8b225038985bede44b27e';

/// Restores the last session (paused) and from then on keeps it up to
/// date; true when something was restored. Read once at start-up, after
/// the database is opened and the audio handler started (WI-026 does that
/// in `main.dart`).

@ProviderFor(playbackSession)
final playbackSessionProvider = PlaybackSessionProvider._();

/// Restores the last session (paused) and from then on keeps it up to
/// date; true when something was restored. Read once at start-up, after
/// the database is opened and the audio handler started (WI-026 does that
/// in `main.dart`).

final class PlaybackSessionProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Restores the last session (paused) and from then on keeps it up to
  /// date; true when something was restored. Read once at start-up, after
  /// the database is opened and the audio handler started (WI-026 does that
  /// in `main.dart`).
  PlaybackSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackSessionHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return playbackSession(ref);
  }
}

String _$playbackSessionHash() => r'beb2154168129272ae00b05d274f4e0ca345d88f';

/// Records plays in the history as the music plays (`PlayHistoryRecorder`:
/// 30 s or half the track). Read once at start-up, with
/// [playbackSessionProvider] (WI-026); the current play is ended and its
/// heard time written when the provider is disposed.

@ProviderFor(playHistoryRecording)
final playHistoryRecordingProvider = PlayHistoryRecordingProvider._();

/// Records plays in the history as the music plays (`PlayHistoryRecorder`:
/// 30 s or half the track). Read once at start-up, with
/// [playbackSessionProvider] (WI-026); the current play is ended and its
/// heard time written when the provider is disposed.

final class PlayHistoryRecordingProvider
    extends
        $FunctionalProvider<
          PlayHistoryRecorder,
          PlayHistoryRecorder,
          PlayHistoryRecorder
        >
    with $Provider<PlayHistoryRecorder> {
  /// Records plays in the history as the music plays (`PlayHistoryRecorder`:
  /// 30 s or half the track). Read once at start-up, with
  /// [playbackSessionProvider] (WI-026); the current play is ended and its
  /// heard time written when the provider is disposed.
  PlayHistoryRecordingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playHistoryRecordingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playHistoryRecordingHash();

  @$internal
  @override
  $ProviderElement<PlayHistoryRecorder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlayHistoryRecorder create(Ref ref) {
    return playHistoryRecording(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayHistoryRecorder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayHistoryRecorder>(value),
    );
  }
}

String _$playHistoryRecordingHash() =>
    r'f7f5aa7648ec8596b5e4bb6c842792b55763c2f0';
