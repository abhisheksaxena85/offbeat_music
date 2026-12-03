import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart' show basicLocaleListResolution;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../history/data/history_providers.dart';
import '../../library/data/library_providers.dart';
import '../domain/playback_session.dart';
import '../domain/saved_queue.dart';
import 'audio_providers.dart';
import 'drift_playback_session_repository.dart';
import 'drift_saved_queue_repository.dart';
import 'play_history_recorder.dart';
import 'playback_providers.dart';
import 'playback_session_keeper.dart';
import 'queue_controls.dart';

part 'queue_providers.g.dart';

// Queue operations, saved queues and the last session (WI-025). Screens
// call queueControlsProvider; the queue itself is read from
// playQueueProvider / upNextProvider (playback_providers.dart).

@Riverpod(keepAlive: true)
PlaybackSessionRepository playbackSessionRepository(Ref ref) =>
    DriftPlaybackSessionRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
SavedQueueRepository savedQueueRepository(Ref ref) =>
    DriftSavedQueueRepository(ref.watch(appDatabaseProvider));

/// Studio's saved queues, newest first.
@riverpod
Stream<List<SavedQueue>> savedQueues(Ref ref) =>
    ref.watch(savedQueueRepositoryProvider).watchAll();

/// Play tracks, play next, add to queue, move, remove, clear, saved queues.
@Riverpod(keepAlive: true)
QueueControls queueControls(Ref ref) => QueueControls(
  handler: ref.watch(audioHandlerProvider),
  trackById: ref.watch(trackRepositoryProvider).byId,
  albumArtwork: ref.watch(albumArtworkFinderProvider),
  savedQueues: ref.watch(savedQueueRepositoryProvider),
  unknownArtist: _phoneStrings().unknownArtist,
);

/// The app's strings in the phone's language (as start-up names the
/// notification channel): queue items are made outside any screen.
AppLocalizations _phoneStrings() => lookupAppLocalizations(
  basicLocaleListResolution(
    PlatformDispatcher.instance.locales,
    AppLocalizations.supportedLocales,
  ),
);

/// Restores the last session (paused) and from then on keeps it up to
/// date; true when something was restored. Read once at start-up, after
/// the database is opened and the audio handler started (WI-026 does that
/// in `main.dart`).
@Riverpod(keepAlive: true)
Future<bool> playbackSession(Ref ref) async {
  final handler = ref.watch(audioHandlerProvider);
  final sessions = ref.watch(playbackSessionRepositoryProvider);
  final restored = await PlaybackSessionRestorer(
    handler,
    sessions,
    ref.watch(queueControlsProvider),
  ).restore();
  final keeper = PlaybackSessionKeeper(
    handler,
    sessions,
    clock: ref.watch(playbackClockProvider),
  )..start();
  ref.onDispose(keeper.dispose);
  return restored;
}

/// Records plays in the history as the music plays (`PlayHistoryRecorder`:
/// 30 s or half the track). Read once at start-up, with
/// [playbackSessionProvider] (WI-026); the current play is ended and its
/// heard time written when the provider is disposed.
@Riverpod(keepAlive: true)
PlayHistoryRecorder playHistoryRecording(Ref ref) {
  final recorder = PlayHistoryRecorder(
    ref.watch(audioHandlerProvider),
    ref.watch(playEventRepositoryProvider),
    clock: ref.watch(playbackClockProvider),
  )..start();
  ref.onDispose(recorder.dispose);
  return recorder;
}
