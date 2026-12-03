import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../domain/audio_focus.dart';
import 'android_device_equalizer.dart';
import 'android_device_loudness.dart';
import 'audio_session_focus.dart';
import 'channel_device_effects.dart';
import 'channel_source_availability.dart';
import 'crossfade_engine.dart';
import 'just_audio_engine.dart';
import 'offbeat_audio_handler.dart';

/// Id of the Android notification channel for playback (part of the
/// installed app's state: never change it).
const playbackChannelId = 'offbeat.playback';

/// Android drawable of the notification's small icon
/// (`res/drawable/ic_stat_offbeat.xml`).
const playbackNotificationIcon = 'drawable/ic_stat_offbeat';

/// How audio_service shows the app's playback (S-70): the notification
/// channel, its small icon, and artwork scaled to 512 px for the
/// notification and lock screen (the cached thumbnail is 1024 px).
///
/// The service stays in the foreground while paused
/// (`androidStopForegroundOnPause: false`): from Android 12 an app in the
/// background may not bring a service back to the foreground, so after a
/// call paused playback, resuming would play without a foreground service
/// (`ForegroundServiceStartNotAllowedException`, seen on the API 37
/// emulator, WI-024 session 4). Cost: on Android 13 and older a paused
/// notification cannot be swiped away; swiping the app away from recent
/// apps while paused stops the service (`OffbeatAudioHandler.onTaskRemoved`).
AudioServiceConfig offbeatAudioServiceConfig({
  required String channelName,
  required String channelDescription,
}) => AudioServiceConfig(
  androidNotificationChannelId: playbackChannelId,
  androidNotificationChannelName: channelName,
  androidNotificationChannelDescription: channelDescription,
  androidNotificationIcon: playbackNotificationIcon,
  androidStopForegroundOnPause: false,
  artDownscaleWidth: 512,
  artDownscaleHeight: 512,
);

/// Sets the audio session up for music and starts the background audio
/// service with the app's handler (two just_audio players, each with the
/// device's equalizer (WI-041) and loudness enhancer (WI-042, "Normalise
/// volume") in its own audio pipeline and Bass boost / Wider stereo on its
/// own audio session (WI-058): the second one plays only while
/// crossfade is on (WI-043); the source check, the audio focus and the
/// user's interruption settings). Call once, before the first frame.
Future<OffbeatAudioHandler> startOffbeatAudio({
  required InterruptionPreferences preferences,
  required AudioServiceConfig config,
}) async {
  final focus = await AudioSessionFocus.configure();
  return AudioService.init(
    builder: () {
      final equalizer = AndroidDeviceEqualizer();
      final loudness = AndroidDeviceLoudness();
      final secondEqualizer = AndroidDeviceEqualizer();
      final secondLoudness = AndroidDeviceLoudness();
      final player = _player(equalizer, loudness);
      final secondPlayer = _player(secondEqualizer, secondLoudness);
      return OffbeatAudioHandler(
        JustAudioEngine(player: player),
        ChannelSourceAvailability(),
        focus: focus,
        preferences: preferences,
        equalizer: equalizer,
        loudness: loudness,
        effects: ChannelDeviceEffects(player.androidAudioSessionIdStream),
        secondPlayer: CrossfadePlayer(
          JustAudioEngine(player: secondPlayer),
          equalizer: secondEqualizer,
          loudness: secondLoudness,
          effects: ChannelDeviceEffects(
            secondPlayer.androidAudioSessionIdStream,
          ),
        ),
      );
    },
    config: config,
  );
}

/// One just_audio player with its own equalizer and loudness enhancer (in
/// that order) in its audio pipeline.
AudioPlayer _player(
  AndroidDeviceEqualizer equalizer,
  AndroidDeviceLoudness loudness,
) => AudioPlayer(
  handleInterruptions: false,
  audioPipeline: AudioPipeline(
    androidAudioEffects: [equalizer.effect, loudness.effect],
  ),
);
