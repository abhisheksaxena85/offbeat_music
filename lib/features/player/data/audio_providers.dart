import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'offbeat_audio_handler.dart';

part 'audio_providers.g.dart';

/// The app's audio handler (ADR-006, WI-024): started once before the first
/// frame (`startOffbeatAudio` in `main.dart`), which overrides this provider
/// with it. Tests override it with a handler on fakes.
@Riverpod(keepAlive: true)
OffbeatAudioHandler audioHandler(Ref ref) => throw StateError(
  'audioHandlerProvider was not overridden: start the audio service with '
  'startOffbeatAudio() and override the provider.',
);
