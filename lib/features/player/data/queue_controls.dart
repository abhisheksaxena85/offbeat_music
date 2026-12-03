import 'dart:io';

import 'package:audio_service/audio_service.dart';

import '../../history/domain/play_source.dart';
import '../../library/domain/media_id.dart';
import '../../library/domain/track.dart';
import '../domain/saved_queue.dart';
import 'media_items.dart';
import 'offbeat_audio_handler.dart';

/// Finds a track in the library by id (null when it is not there any more).
typedef TrackLookup = Future<Track?> Function(MediaId id);

/// Finds an album's large artwork thumbnail (null when it has none).
typedef AlbumArtworkLookup = Future<File?> Function(MediaId albumId);

/// What screens do with the queue (WI-025, the `queueControlsProvider`):
/// play tracks, play next, add to queue, move, remove and clear in Up Next,
/// and Studio's saved queues. Tracks become queue items with their album
/// artwork ([OffbeatMediaItems.fromTrack]); the handler does the rest.
final class QueueControls {
  QueueControls({
    required this._handler,
    required this._trackById,
    required this._albumArtwork,
    required this._savedQueues,
    required this._unknownArtist,
  });

  final OffbeatAudioHandler _handler;
  final TrackLookup _trackById;
  final AlbumArtworkLookup _albumArtwork;
  final SavedQueueRepository _savedQueues;

  /// What a queue item shows for a song without an artist tag (BUG-010):
  /// "Unknown artist" in the phone's language.
  final String _unknownArtist;

  /// Replaces the queue with [tracks] and plays from the one at
  /// [startIndex]. [source] is where the queue was started from (WI-055):
  /// each play in it is recorded with it, and Home's "Jump back in" lists
  /// albums, playlists and Liked songs by it. Screens pass the album,
  /// artist or playlist (or [PlaySource.liked]) whose songs they play, and
  /// [PlaySource.other] for any other list.
  Future<void> playTracks(
    List<Track> tracks, {
    int startIndex = 0,
    PlaySource source = PlaySource.other,
  }) async {
    await _handler.setQueue(
      await itemsFor(tracks),
      startIndex: startIndex,
      source: source,
    );
    if (_handler.queue.value.isNotEmpty) await _handler.play();
  }

  /// Puts [tracks] right after the current track ("Play next").
  Future<void> playNext(List<Track> tracks) async =>
      _handler.playNext(await itemsFor(tracks));

  /// Puts [tracks] at the end of the queue ("Add to queue").
  Future<void> addToQueue(List<Track> tracks) async =>
      _handler.addToQueue(await itemsFor(tracks));

  /// Moves the entry at [from] in Up Next to [to] (positions in the Up
  /// Next list, `upNextProvider`).
  Future<void> moveUpNext(int from, int to) => _handler.moveUpNext(from, to);

  /// Removes the queue entry at [queueIndex] (`QueueEntry.index`); not the
  /// current one.
  Future<void> remove(int queueIndex) => _handler.removeQueueItemAt(queueIndex);

  /// Removes everything but the current track ("Clear").
  Future<void> clearUpNext() => _handler.clearUpNext();

  /// Saves the queue, in the order it plays, as [name] ("Save queue").
  /// Throws a [StateError] when the queue is empty and an [ArgumentError]
  /// when the name is blank.
  Future<SavedQueue> saveQueue(String name) {
    final items = _handler.queue.value;
    if (items.isEmpty) throw StateError('The queue is empty');
    final order = _handler.playOrder;
    final ids = [
      for (final i
          in order.length == items.length
              ? order
              : [for (var i = 0; i < items.length; i++) i])
        MediaId.parse(items[i].id),
    ];
    return _savedQueues.save(name, ids);
  }

  /// Replaces the queue with the saved queue [id] and plays it from its
  /// first track, as [PlaySource.other] (a saved queue is none of the
  /// sources Home lists). Tracks no longer in the library are left out.
  /// Returns
  /// false (and leaves the queue alone) when none of its tracks is left.
  Future<bool> playSavedQueue(int id) async {
    final tracks = await tracksFor(await _savedQueues.trackIds(id));
    if (tracks.isEmpty) return false;
    await playTracks([
      for (final (_, track) in tracks) track,
    ], source: PlaySource.other);
    return true;
  }

  Future<void> renameSavedQueue(int id, String name) =>
      _savedQueues.rename(id, name);

  Future<bool> deleteSavedQueue(int id) => _savedQueues.delete(id);

  /// Shows [track] as it now reads wherever it is queued (WI-046: after a
  /// tag edit): its title, artist, album and artwork in Up Next, Now
  /// Playing and the media notification, without a break in playback.
  /// Nothing happens when it is not queued.
  Future<void> refresh(Track track) async {
    if (!_handler.queue.value.any((item) => item.id == track.id.value)) {
      return;
    }
    final [item] = await itemsFor([track]);
    await _handler.updateMediaItem(item);
  }

  /// The tracks of [ids] still in the library, each with its index in
  /// [ids].
  Future<List<(int, Track)>> tracksFor(List<MediaId> ids) async {
    final found = <(int, Track)>[];
    for (var i = 0; i < ids.length; i++) {
      final track = await _trackById(ids[i]);
      if (track != null) found.add((i, track));
    }
    return found;
  }

  /// Queue items for [tracks], each album's artwork looked up once.
  Future<List<MediaItem>> itemsFor(List<Track> tracks) async {
    final artwork = <MediaId, File?>{};
    final items = <MediaItem>[];
    for (final track in tracks) {
      final album = track.albumId;
      if (!artwork.containsKey(album)) {
        artwork[album] = await _albumArtwork(album);
      }
      items.add(
        OffbeatMediaItems.fromTrack(
          track,
          albumArtwork: artwork[album],
          unknownArtist: _unknownArtist,
        ),
      );
    }
    return items;
  }
}
