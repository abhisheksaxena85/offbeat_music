import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../../library/domain/media_id.dart';
import '../domain/play_event_repository.dart';
import 'drift_play_event_repository.dart';

part 'history_providers.g.dart';

// Play history (WI-025). Plays are recorded by the player
// (`PlayHistoryRecorder`, `playHistoryRecordingProvider`) with the rule in
// `PlayCountRule`.

@Riverpod(keepAlive: true)
PlayEventRepository playEventRepository(Ref ref) =>
    DriftPlayEventRepository(ref.watch(appDatabaseProvider));

/// How many times the track [trackId] has been played (counted plays).
@riverpod
Stream<int> playCount(Ref ref, MediaId trackId) =>
    ref.watch(playEventRepositoryProvider).watchPlayCount(trackId);

/// When the track [trackId] was last played, or null when never (S-54,
/// WI-046).
@riverpod
Stream<DateTime?> lastPlayed(Ref ref, MediaId trackId) =>
    ref.watch(playEventRepositoryProvider).watchLastPlayed(trackId);
