import 'package:audio_session/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_session_focus.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';

void main() {
  test('the session is set up for music, ducked by the system', () {
    const config = AudioSessionFocus.configuration;
    expect(config.androidAudioAttributes!.usage, AndroidAudioUsage.media);
    expect(
      config.androidAudioAttributes!.contentType,
      AndroidAudioContentType.music,
    );
    expect(config.androidAudioFocusGainType, AndroidAudioFocusGainType.gain);
    expect(config.androidWillPauseWhenDucked, isNot(isTrue));
  });

  test('every audio_session interruption maps to the same kind', () {
    for (final type in AudioInterruptionType.values) {
      for (final begin in [true, false]) {
        expect(
          AudioSessionFocus.interruptionOf(AudioInterruptionEvent(begin, type)),
          AudioInterruption(
            begin: begin,
            kind: InterruptionKind.values.byName(type.name),
          ),
        );
      }
    }
    expect(
      InterruptionKind.values,
      hasLength(AudioInterruptionType.values.length),
    );
  });
}
