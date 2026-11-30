import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:offbeat_music/features/player/data/just_audio_engine.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';

/// The adapter's mapping from just_audio values. (Playing through a real
/// `AudioPlayer` needs the platform; that is checked on the device.)
void main() {
  test('snapshotOf copies every field of a player event', () {
    final at = DateTime.utc(2026, 11, 30, 9, 15);
    final snapshot = JustAudioEngine.snapshotOf(
      PlayerEvent(
        playing: true,
        playbackEvent: PlaybackEvent(
          processingState: ProcessingState.buffering,
          updateTime: at,
          updatePosition: const Duration(seconds: 7),
          bufferedPosition: const Duration(seconds: 30),
          duration: const Duration(minutes: 4),
          currentIndex: 2,
        ),
      ),
    );

    expect(
      snapshot,
      EngineSnapshot(
        playing: true,
        processing: EngineProcessing.buffering,
        index: 2,
        updatePosition: const Duration(seconds: 7),
        updateTime: at,
        bufferedPosition: const Duration(seconds: 30),
        duration: const Duration(minutes: 4),
      ),
    );
  });

  test('every processing state has the engine state of the same name', () {
    for (final state in ProcessingState.values) {
      final snapshot = JustAudioEngine.snapshotOf(
        PlayerEvent(playbackEvent: PlaybackEvent(processingState: state)),
      );
      expect(snapshot.processing.name, state.name);
    }
    expect(EngineProcessing.values, hasLength(ProcessingState.values.length));
  });

  test('nothing loaded: no index, no duration, not playing', () {
    final snapshot = JustAudioEngine.snapshotOf(PlayerEvent());
    expect(snapshot.playing, isFalse);
    expect(snapshot.processing, EngineProcessing.idle);
    expect(snapshot.index, isNull);
    expect(snapshot.duration, isNull);
  });

  test('engineExceptionOf keeps index, code and message', () {
    final error = JustAudioEngine.engineExceptionOf(
      PlayerException(0, 'Source error', 4),
    );
    expect(error.index, 4);
    expect(error.code, 0);
    expect(error.message, 'Source error');
  });

  test('an aborted load is not a failure (BUG-002)', () {
    expect(
      JustAudioEngine.isAbort(
        PlayerInterruptedException('Loading interrupted'),
      ),
      isTrue,
    );
    expect(
      JustAudioEngine.isAbort(
        PlayerException(JustAudioEngine.abortCode, 'Connection aborted', 1),
      ),
      isTrue,
    );
    expect(
      JustAudioEngine.isAbort(PlayerException(0, 'Source error', 1)),
      isFalse,
    );
    expect(JustAudioEngine.isAbort(StateError('other')), isFalse);
  });
}
