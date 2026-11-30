import 'dart:async';

import 'package:offbeat_music/features/player/domain/audio_focus.dart';

/// An [AudioFocus] the test drives: [interrupt] and [unplug] send what
/// Android would.
final class FakeAudioFocus implements AudioFocus {
  final _interruptions = StreamController<AudioInterruption>.broadcast(
    sync: true,
  );
  final _noisy = StreamController<void>.broadcast(sync: true);

  @override
  Stream<AudioInterruption> get interruptions => _interruptions.stream;

  @override
  Stream<void> get becomingNoisy => _noisy.stream;

  void interrupt(InterruptionKind kind, {required bool begin}) =>
      _interruptions.add(AudioInterruption(begin: begin, kind: kind));

  /// Headphones went away.
  void unplug() => _noisy.add(null);

  bool get hasListener => _interruptions.hasListener || _noisy.hasListener;
}

/// [InterruptionPreferences] the test sets; both on, as the app's defaults.
final class FakeInterruptionPreferences implements InterruptionPreferences {
  @override
  bool resumeAfterCall = true;

  @override
  bool pauseOnHeadphonesDisconnect = true;
}
