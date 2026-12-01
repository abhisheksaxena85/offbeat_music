import '../../library/domain/media_id.dart';
import 'playlist.dart';
import 'playlist_entry.dart';

/// Stores the playlists made in the app and their ordered entries (ADR-004).
///
/// Entry positions of a playlist are always 0…n-1 without gaps: inserting,
/// moving and removing shift the other entries. Every change to a playlist
/// or its entries sets its `updatedAt`. Timestamps come from the clock the
/// implementation is given and come back in UTC with whole milliseconds.
abstract interface class PlaylistRepository {
  /// Creates a playlist and returns it with its new id.
  Future<Playlist> create({
    required String name,
    String? description,
    String? coverPath,
    bool isSmart = false,
  });

  /// The playlist with [id], or null when there is none.
  Future<Playlist?> byId(int id);

  /// Every playlist, in no particular order.
  Future<List<Playlist>> all();

  /// The playlist with [id], or null when there is none; updates on every
  /// change to it (S-21, WI-035).
  Stream<Playlist?> watchById(int id);

  /// Saves the name, description, cover and smart flag of [playlist] and
  /// returns the stored playlist, or null when there is no playlist with its
  /// id. Its `createdAt` and `updatedAt` are ignored.
  Future<Playlist?> update(Playlist playlist);

  /// Removes the playlist with [id], its entries and its smart rule. Returns
  /// false when there was none.
  Future<bool> delete(int id);

  /// Puts back a deleted [playlist] with its own id and times and its
  /// [entries] (ids, positions and times as they were): "Undo" after a
  /// delete (WI-035), so pins and play history that name the id find it
  /// again. Its smart rule is not restored. Throws [StateError] when a
  /// playlist with its id exists.
  Future<void> restore(Playlist playlist, List<PlaylistEntry> entries);

  /// The entries of the playlist with [playlistId], in order; empty when it
  /// has none or does not exist.
  Future<List<PlaylistEntry>> entries(int playlistId);

  /// [entries], updated on every change to them (S-21, WI-035).
  Stream<List<PlaylistEntry>> watchEntries(int playlistId);

  /// Inserts [trackIds] in the given order at position [at] (default: the
  /// end) of the playlist with [playlistId] and returns the new entries.
  /// Entries from [at] on move down. A track may be added more than once.
  ///
  /// Throws [ArgumentError] when there is no such playlist and [RangeError]
  /// when [at] is not within 0…n.
  Future<List<PlaylistEntry>> insert(
    int playlistId,
    List<MediaId> trackIds, {
    int? at,
  });

  /// Moves the entry with [entryId] to position [to]; the entries between
  /// its old and new place shift by one. Returns false when there is no such
  /// entry.
  ///
  /// Throws [RangeError] when [to] is not within 0…n-1.
  Future<bool> move(int entryId, int to);

  /// Removes the entry with [entryId]; the entries after it move up. Returns
  /// false when there was none.
  Future<bool> removeEntry(int entryId);
}
