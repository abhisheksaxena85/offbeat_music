import 'media_id.dart';
import 'track.dart';

/// What the source returned when lyrics were read for a track.
enum LyricsKind {
  /// The file has no lyrics ("No lyrics for this song"); cached so the file
  /// is not read again.
  none,

  /// Unsynced text, shown as a plain scroll.
  plain,

  /// Timed lines (LRC), followed in sync (S-33).
  synced,
}

/// Lyrics read once from a track's file and kept for the lyrics sheet and
/// lyric search (S-12, S-33).
final class LyricsCacheEntry {
  const LyricsCacheEntry({
    required this.trackId,
    required this.kind,
    required this.text,
    required this.trackModifiedAt,
    required this.cachedAt,
  }) : assert(
         (kind == LyricsKind.none) == (text == ''),
         'text is empty exactly when kind is none',
       );

  final MediaId trackId;
  final LyricsKind kind;

  /// Plain text or LRC source; empty for [LyricsKind.none].
  final String text;

  /// The track's `dateModified` when the lyrics were read.
  final DateTime trackModifiedAt;
  final DateTime cachedAt;

  /// True when [track]'s file changed since the lyrics were read.
  bool isStaleFor(Track track) =>
      track.id != trackId || track.dateModified != trackModifiedAt;

  @override
  bool operator ==(Object other) =>
      other is LyricsCacheEntry &&
      other.trackId == trackId &&
      other.kind == kind &&
      other.text == text &&
      other.trackModifiedAt == trackModifiedAt &&
      other.cachedAt == cachedAt;

  @override
  int get hashCode =>
      Object.hash(trackId, kind, text, trackModifiedAt, cachedAt);

  @override
  String toString() => 'LyricsCacheEntry($trackId, ${kind.name})';
}
