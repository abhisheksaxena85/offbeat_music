import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/audio_startup.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

void main() {
  test('the service shows playback on its own channel with the app icon', () {
    final strings = AppLocalizationsEn();
    final config = offbeatAudioServiceConfig(
      channelName: strings.playbackChannelName,
      channelDescription: strings.playbackChannelDescription,
    );

    expect(config.androidNotificationChannelId, 'offbeat.playback');
    expect(config.androidNotificationChannelName, 'Playback');
    expect(
      config.androidNotificationChannelDescription,
      "What's playing, with controls",
    );
    expect(config.androidNotificationIcon, 'drawable/ic_stat_offbeat');
    expect(
      config.androidStopForegroundOnPause,
      isFalse,
      reason: 'Android 12+ refuses to bring the service back after a call',
    );
    expect(config.artDownscaleWidth, 512);
    expect(config.artDownscaleHeight, 512);
  });

  test('the handler provider must be overridden', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      () => container.read(audioHandlerProvider),
      throwsA(predicate((e) => e.toString().contains('was not overridden'))),
    );
  });
}
