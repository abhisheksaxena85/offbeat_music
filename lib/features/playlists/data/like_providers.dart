import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../../library/data/library_providers.dart';
import '../../library/domain/media_id.dart';
import '../../library/domain/track.dart';
import '../domain/like.dart';
import '../domain/like_repository.dart';
import 'drift_like_repository.dart';

part 'like_providers.g.dart';

// Likes and the "Liked songs" playlist (WI-025). "Liked songs" is not a
// stored playlist: it is every liked track, newest like first.

@Riverpod(keepAlive: true)
LikeRepository likeRepository(Ref ref) =>
    DriftLikeRepository(ref.watch(appDatabaseProvider));

/// Whether the track [trackId] is liked (the heart on rows and Now Playing).
@riverpod
Stream<bool> isLiked(Ref ref, MediaId trackId) =>
    ref.watch(likeRepositoryProvider).watchIsLiked(trackId);

/// The "Liked songs" playlist: the liked tracks still in the library, newest
/// like first. A like stays when its track leaves the library (user data is
/// kept, WI-020) and shows again when a scan finds the track.
@riverpod
Stream<List<Track>> likedSongs(Ref ref) {
  final tracks = ref.watch(trackRepositoryProvider);
  return ref.watch(likeRepositoryProvider).watchAll().asyncMap((likes) async {
    final found = await Future.wait([
      for (final like in likes) tracks.byId(like.trackId),
    ]);
    return [for (final track in found) ?track];
  });
}

/// Likes and unlikes tracks.
final class LikeControls {
  LikeControls(this._likes, {this._clock = DateTime.now});

  final LikeRepository _likes;
  final DateTime Function() _clock;

  Future<void> like(MediaId trackId) =>
      _likes.save(Like(trackId: trackId, likedAt: _clock()));

  Future<void> unlike(MediaId trackId) => _likes.delete(trackId);

  /// Likes [trackId] when it is not liked, else unlikes it; returns whether
  /// it is liked now.
  Future<bool> toggle(MediaId trackId) async {
    if (await _likes.forTrack(trackId) != null) {
      await unlike(trackId);
      return false;
    }
    await like(trackId);
    return true;
  }
}

@Riverpod(keepAlive: true)
LikeControls likeControls(Ref ref) =>
    LikeControls(ref.watch(likeRepositoryProvider));
