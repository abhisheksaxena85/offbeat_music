import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/domain/play_source.dart';
import '../../../player/data/playback_providers.dart';
import '../../../player/data/queue_providers.dart';
import '../../domain/track.dart';

part 'collection_player.g.dart';

// How the album and artist screens (S-20, S-22; WI-034) start their
// queues: Play, Shuffle and a tapped track. Each queue carries the album
// or artist it was started from (WI-055), so its plays are recorded with
// it and Home's "Jump back in" can list it.

/// Starts a collection's songs (an album's, an artist's) as the queue.
///
/// - [play]: shuffle off, from the first song: Play plays the collection in
///   its order (the screen has Shuffle beside it for the other way).
/// - [shuffle]: shuffle on, from a random song; the rest of the play order
///   is shuffled after it (`StartFirstShuffleOrder`).
/// - [playFrom]: from the tapped song, the shuffle setting as it is.
/// - [playAt]: from the song at an index (a playlist may hold a song twice,
///   WI-035), the shuffle setting as it is.
///
/// Nothing happens for an empty list, or (for [playFrom], [playAt]) a song
/// not in it.
final class CollectionPlayer {
  CollectionPlayer({
    required this._playTracks,
    required this._setShuffle,
    required this._random,
  });

  final Future<void> Function(
    List<Track> tracks, {
    int startIndex,
    PlaySource source,
  })
  _playTracks;
  final Future<void> Function(bool enabled) _setShuffle;
  final math.Random _random;

  Future<void> play(List<Track> tracks, PlaySource source) async {
    if (tracks.isEmpty) return;
    await _setShuffle(false);
    await _playTracks(tracks, source: source);
  }

  Future<void> shuffle(List<Track> tracks, PlaySource source) async {
    if (tracks.isEmpty) return;
    await _setShuffle(true);
    await _playTracks(
      tracks,
      startIndex: _random.nextInt(tracks.length),
      source: source,
    );
  }

  Future<void> playFrom(
    List<Track> tracks,
    Track track,
    PlaySource source,
  ) async {
    final index = tracks.indexWhere((t) => t.id == track.id);
    if (index < 0) return;
    await _playTracks(tracks, startIndex: index, source: source);
  }

  Future<void> playAt(List<Track> tracks, int index, PlaySource source) async {
    if (index < 0 || index >= tracks.length) return;
    await _playTracks(tracks, startIndex: index, source: source);
  }
}

/// Where Shuffle's first song comes from (tests give a seeded one).
@Riverpod(keepAlive: true)
math.Random shuffleStartRandom(Ref ref) => math.Random();

@riverpod
CollectionPlayer collectionPlayer(Ref ref) {
  final queue = ref.watch(queueControlsProvider);
  final player = ref.watch(playerControlsProvider);
  return CollectionPlayer(
    playTracks: queue.playTracks,
    setShuffle: player.setShuffle,
    random: ref.watch(shuffleStartRandomProvider),
  );
}
