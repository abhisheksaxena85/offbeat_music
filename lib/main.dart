import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/player/data/audio_providers.dart';
import 'features/player/data/audio_startup.dart';
import 'features/player/data/settings_interruption_preferences.dart';
import 'features/settings/data/shared_preferences_settings_repository.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Background audio (WI-024): started before the first frame so the
  // notification, lock screen and headset buttons reach the same handler as
  // the screens. The settings store is read here for "Resume after a call"
  // and "Pause when headphones disconnect"; the app's settings providers are
  // overridden with the loaded store in WI-026.
  final settings = await SharedPreferencesSettingsRepository.load();
  final strings = lookupAppLocalizations(
    basicLocaleListResolution(
      PlatformDispatcher.instance.locales,
      AppLocalizations.supportedLocales,
    ),
  );
  final audioHandler = await startOffbeatAudio(
    preferences: SettingsInterruptionPreferences(settings),
    config: offbeatAudioServiceConfig(
      channelName: strings.playbackChannelName,
      channelDescription: strings.playbackChannelDescription,
    ),
  );

  runApp(
    ProviderScope(
      overrides: [audioHandlerProvider.overrideWithValue(audioHandler)],
      child: const OffbeatApp(),
    ),
  );
}
