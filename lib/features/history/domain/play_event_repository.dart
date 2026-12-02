import '../../library/domain/media_id.dart';
import 'play_event.dart';
import 'play_source.dart';

/// Stores play history (S-26, S-62; ADR-004).
///
/// Timestamps come back in UTC and, like durations, with whole milliseconds.
abstract interface class PlayEventRepository {
  /// Records a play of [trackId] that started at [playedAt], from a queue
  /// started from [source], and returns it with its new id.
  Future<PlayEvent> record({
    required MediaId trackId,
    required DateTime playedAt,
    required Duration listened,
    PlaySource source = PlaySource.other,
  });

  /// The play with [id], or null when there is none.
  Future<PlayEvent?> byId(int id);

  /// Every play, newest first.
  Future<List<PlayEvent>> all();

  /// How many plays of [trackId] are recorded; updates on every change
  /// (WI-025: play counts per track).
  Stream<int> watchPlayCount(MediaId trackId);

  /// When the newest recorded play of [trackId] started (UTC), or null when
  /// it was never played; updates on every change (S-54 "Last played",
  /// WI-046).
  Stream<DateTime?> watchLastPlayed(MediaId trackId);

  /// Saves the track, time, listened duration and source of [event].
  /// Returns false when there is no play with its id.
  Future<bool> update(PlayEvent event);

  /// Removes the play with [id]. Returns false when there was none.
  Future<bool> delete(int id);

  /// Removes every play (S-26 "Clear", WI-045) and returns how many there
  /// were. Play counts, Home's recent lists, daily mixes and listening
  /// stats all start again from nothing.
  Future<int> clear();
}
