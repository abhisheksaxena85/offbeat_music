/// Other audio and the outside world interrupting playback (WI-024): calls,
/// navigation prompts, other music apps, headphones being unplugged. The
/// app's implementation is `AudioSessionFocus` (audio_session, configured
/// for music); tests use a fake. Pure Dart.
abstract interface class AudioFocus {
  Stream<AudioInterruption> get interruptions;

  /// Audio is about to come out of the speaker because headphones (wired or
  /// Bluetooth) went away (Android's "becoming noisy").
  Stream<void> get becomingNoisy;
}

/// What an interruption asks of the player.
enum InterruptionKind {
  /// Pause for a while, then carry on (a call, a voice prompt).
  pause,

  /// Play quieter for a while (a navigation prompt). Android 8+ ducks music
  /// itself and does not send these; older versions do.
  duck,

  /// Pause, possibly for good (another app started playing music).
  unknown,
}

/// An interruption starting ([begin]) or ending.
final class AudioInterruption {
  const AudioInterruption({required this.begin, required this.kind});

  final bool begin;
  final InterruptionKind kind;

  @override
  bool operator ==(Object other) =>
      other is AudioInterruption && other.begin == begin && other.kind == kind;

  @override
  int get hashCode => Object.hash(begin, kind);

  @override
  String toString() =>
      'AudioInterruption(${begin ? 'begin' : 'end'}, ${kind.name})';
}

/// The user's choices for interruptions (S-51, "When something
/// interrupts"), read each time one happens. The settings store keeps them
/// (`SettingsRepository.resumeAfterCall`, `.pauseOnHeadphonesDisconnect`).
abstract interface class InterruptionPreferences {
  /// Play again when a pausing interruption (a call) ends, if it paused
  /// playback.
  bool get resumeAfterCall;

  /// Pause when headphones are disconnected.
  bool get pauseOnHeadphonesDisconnect;
}
