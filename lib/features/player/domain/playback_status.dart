/// Where playback is, as screens show it (WI-025). Pure Dart.
enum PlayerPhase {
  /// Nothing loaded, or stopped.
  idle,

  /// The current item is being opened.
  loading,

  /// Waiting for data (shown as a spinner on the play button).
  buffering,

  /// Ready to play or playing.
  ready,

  /// The end of the queue was reached (repeat off).
  completed,

  /// Nothing more could be played; see [PlaybackStatus.errorMessage].
  error,
}

/// Play / pause and phase of the player (the `playbackStatusProvider`).
///
/// Changes only when one of its fields does, unlike the position, so a play
/// button that watches it is not rebuilt while the music runs.
final class PlaybackStatus {
  const PlaybackStatus({
    this.playing = false,
    this.phase = PlayerPhase.idle,
    this.errorMessage,
  });

  /// Nothing loaded.
  static const idle = PlaybackStatus();

  /// Whether the player plays, or will as soon as it is [PlayerPhase.ready].
  final bool playing;
  final PlayerPhase phase;

  /// Why playback stopped, while [phase] is [PlayerPhase.error].
  final String? errorMessage;

  /// Waiting for the current item to open or for data.
  bool get isWaiting =>
      phase == PlayerPhase.loading || phase == PlayerPhase.buffering;

  /// Whether the play / pause button shows pause.
  bool get showsPause =>
      playing && phase != PlayerPhase.completed && phase != PlayerPhase.error;

  @override
  bool operator ==(Object other) =>
      other is PlaybackStatus &&
      other.playing == playing &&
      other.phase == phase &&
      other.errorMessage == errorMessage;

  @override
  int get hashCode => Object.hash(playing, phase, errorMessage);

  @override
  String toString() =>
      'PlaybackStatus(playing: $playing, ${phase.name}'
      '${errorMessage == null ? '' : ', $errorMessage'})';
}
