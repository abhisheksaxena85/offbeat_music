import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/domain/play_source.dart';
import '../../../player/data/queue_providers.dart';
import '../../data/library_providers.dart';
import '../../domain/album.dart';
import '../../domain/media_id.dart';
import '../../domain/pin.dart';
import '../../domain/track.dart';
import 'collection_player.dart';
import 'library_controller.dart';

part 'album_controller.g.dart';

// The shared Album controller (S-20; WI-034): Simple's Album and Studio's
// show the same album and tracklist from this controller; only their
// layouts differ (ADR-001). The album and its tracks are WI-023's watched
// queries, so the screen follows a rescan (a gone album reads as null).

/// What the Album screen shows: the album and its tracks in album order
/// (disc, track number, title).
final class AlbumContent {
  const AlbumContent({required this.album, required this.tracks});

  final Album album;
  final List<Track> tracks;

  /// The album's length: its tracks' lengths added up.
  Duration get length =>
      tracks.fold(Duration.zero, (sum, track) => sum + track.duration);

  @override
  bool operator ==(Object other) =>
      other is AlbumContent &&
      other.album == album &&
      _sameTracks(other.tracks, tracks);

  @override
  int get hashCode => Object.hash(album, Object.hashAll(tracks));

  static bool _sameTracks(List<Track> a, List<Track> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The album [albumId] and its tracks; null when the album is not in the
/// library (removed by a rescan). Play, Shuffle and a tapped track start
/// the album as the queue with the album as its source (WI-055).
@riverpod
class AlbumController extends _$AlbumController {
  @override
  Future<AlbumContent?> build(MediaId albumId) async {
    // Both watched before the first await: a change to either rebuilds.
    final album = ref.watch(albumProvider(albumId).future);
    final tracks = ref.watch(albumTracksProvider(albumId).future);
    await Future.wait([album, tracks]);
    final found = await album;
    if (found == null) return null;
    return AlbumContent(album: found, tracks: await tracks);
  }

  PlaySource get _source => AlbumPlaySource(albumId);

  List<Track> get _tracks => state.value?.tracks ?? const [];

  /// Plays the album from its first track, in order (shuffle off).
  Future<void> play() =>
      ref.read(collectionPlayerProvider).play(_tracks, _source);

  /// Plays the album shuffled, from a random track (shuffle on).
  Future<void> shuffle() =>
      ref.read(collectionPlayerProvider).shuffle(_tracks, _source);

  /// Plays the album from [track], keeping the shuffle setting.
  Future<void> playTrack(Track track) =>
      ref.read(collectionPlayerProvider).playFrom(_tracks, track, _source);

  /// "More options" (WI-039): puts the album's songs right after the
  /// current song, in album order (starts them when nothing is queued).
  Future<void> playNext() async {
    if (_tracks.isEmpty) return;
    await ref.read(queueControlsProvider).playNext(_tracks);
  }

  /// "More options": puts the album's songs at the end of the queue.
  Future<void> addToQueue() async {
    if (_tracks.isEmpty) return;
    await ref.read(queueControlsProvider).addToQueue(_tracks);
  }

  /// "More options": pins the album to the Library's Pinned row, or unpins
  /// it; returns whether it is pinned now. Read the state from
  /// `isPinnedProvider(AlbumPin(albumId))`.
  Future<bool> togglePin() =>
      ref.read(libraryControllerProvider.notifier).togglePin(AlbumPin(albumId));
}
