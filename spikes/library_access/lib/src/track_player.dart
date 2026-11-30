// WI-019 spike (throwaway): the smallest wrapper around just_audio that the
// spike page needs, so widget tests can swap in a fake. Never imported by the
// main app's `lib/`.

import 'package:just_audio/just_audio.dart';

/// Plays one library item by its platform URI.
abstract interface class TrackPlayer {
  /// Loads [uri] (`content://` on Android, `ipod-library://` on iOS) and
  /// starts playing. Completes once the source is loaded, with its duration
  /// when the player knows it.
  Future<Duration?> play(String uri);

  Future<void> stop();

  /// Playback position while something is loaded.
  Stream<Duration> get position;

  Future<void> dispose();
}

/// [TrackPlayer] on top of just_audio's [AudioPlayer].
class JustAudioTrackPlayer implements TrackPlayer {
  JustAudioTrackPlayer() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<Duration?> play(String uri) async {
    final duration = await _player.setUrl(uri);
    // play() completes only when playback pauses or stops, so do not await it.
    _player.play().ignore();
    return duration;
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<Duration> get position => _player.positionStream;

  @override
  Future<void> dispose() => _player.dispose();
}
