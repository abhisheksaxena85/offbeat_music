import 'media_id.dart';
import 'track.dart';

/// Tag edits made in the app for one track (S-53, ADR-005 / FEAT-002 A5).
///
/// The file is never rewritten; the override is applied whenever the track
/// is read. A null field means "use the file's tag". "Reset to file tags"
/// deletes the override.
final class TagOverride {
  const TagOverride({
    required this.trackId,
    required this.updatedAt,
    this.title,
    this.artist,
    this.album,
    this.year,
    this.trackNumber,
    this.artworkPath,
  });

  final MediaId trackId;
  final String? title;
  final String? artist;
  final String? album;
  final int? year;
  final int? trackNumber;

  /// Image file chosen as the track's artwork.
  final String? artworkPath;
  final DateTime updatedAt;

  /// True when no field is overridden.
  bool get isEmpty =>
      title == null &&
      artist == null &&
      album == null &&
      year == null &&
      trackNumber == null &&
      artworkPath == null;

  /// [track] with every overridden field replaced. Throws [ArgumentError]
  /// when [track] is not the track this override belongs to.
  Track applyTo(Track track) {
    if (track.id != trackId) {
      throw ArgumentError.value(
        track.id,
        'track',
        'Override for $trackId applied to another track',
      );
    }
    return track.copyWith(
      title: title,
      artist: artist,
      album: album,
      year: year,
      trackNumber: trackNumber,
      artworkPath: artworkPath,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TagOverride &&
      other.trackId == trackId &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.year == year &&
      other.trackNumber == trackNumber &&
      other.artworkPath == artworkPath &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    trackId,
    title,
    artist,
    album,
    year,
    trackNumber,
    artworkPath,
    updatedAt,
  );

  @override
  String toString() => 'TagOverride($trackId)';
}
