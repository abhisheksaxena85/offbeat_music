import 'media_id.dart';
import 'tag_override.dart';
import 'track.dart';

/// Stores the library's tracks and the tag edits made in the app (ADR-004).
///
/// Every read applies the track's [TagOverride], if it has one. Timestamps
/// come back in UTC and, like durations, with whole milliseconds: the
/// precision the database keeps.
abstract interface class TrackRepository {
  /// Adds [track], or replaces the stored track with the same id. Its tag
  /// override is kept.
  ///
  /// Pass the values from the music source, never a track read from here
  /// (that one has the override applied, which would then pass for the
  /// file's tags).
  Future<void> save(Track track);

  /// The track with [id] with its override applied, or null when there is
  /// no such track. Its `albumId` and `artistId` are the album and artist
  /// it is grouped in once its edits are applied (ADR-010).
  Future<Track?> byId(MediaId id);

  /// [byId] as a stream: updates when the track or its override changes
  /// (S-54 Track info shows a tag edit at once; WI-046).
  Stream<Track?> watchById(MediaId id);

  /// The track with [id] as its file's tags have it (no override, its
  /// file's album and artist ids), or null when there is no such track
  /// (S-53 Tag editor: "Reset to file tags", WI-046).
  Future<Track?> fileTrack(MediaId id);

  /// Every track with its override applied, in no particular order.
  Future<List<Track>> all();

  /// Removes the track with [id]. Returns false when there was none.
  ///
  /// Its tag override stays, like every other piece of user data that points
  /// at a track: when a later scan finds the track again, it gets its edits
  /// back.
  Future<bool> delete(MediaId id);

  /// The tag override of the track with [trackId], or null when its file
  /// tags are used as they are.
  Future<TagOverride?> overrideFor(MediaId trackId);

  /// Adds [override], or replaces the track's current one (fields that are
  /// null in [override] go back to the file's tags).
  Future<void> saveOverride(TagOverride override);

  /// Removes the override of the track with [trackId] ("Reset to file
  /// tags"). Returns false when there was none.
  Future<bool> deleteOverride(MediaId trackId);
}
