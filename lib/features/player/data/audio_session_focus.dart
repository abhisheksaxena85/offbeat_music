import 'package:audio_session/audio_session.dart';

import '../domain/audio_focus.dart';

/// [AudioFocus] from audio_session, set up for music (ADR-006, WI-024).
///
/// Android: usage media, content type music, focus gain `gain` (playback
/// with no end), and the system ducks the app for navigation prompts
/// (`androidWillPauseWhenDucked` stays off: Android 8+ ducks music itself;
/// before that audio_session sends a duck interruption). The audio session
/// is activated by just_audio when playback starts.
final class AudioSessionFocus implements AudioFocus {
  AudioSessionFocus._(this._session);

  /// The audio_session configuration the app uses.
  static const configuration = AudioSessionConfiguration.music();

  /// Configures the app's audio session for music.
  static Future<AudioSessionFocus> configure() async {
    final session = await AudioSession.instance;
    await session.configure(configuration);
    return AudioSessionFocus._(session);
  }

  final AudioSession _session;

  @override
  Stream<AudioInterruption> get interruptions =>
      _session.interruptionEventStream.map(interruptionOf);

  @override
  Stream<void> get becomingNoisy => _session.becomingNoisyEventStream;

  /// The interruption for one audio_session event.
  static AudioInterruption interruptionOf(AudioInterruptionEvent event) =>
      AudioInterruption(
        begin: event.begin,
        kind: InterruptionKind.values.byName(event.type.name),
      );
}
