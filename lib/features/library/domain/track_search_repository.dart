import 'media_id.dart';

/// Full-text search over the library's tracks (ADR-004).
///
/// The index holds each track's title, artist and album as the person sees
/// them (tag overrides applied) and its cached lyrics, and follows every
/// change to tracks, overrides and lyrics by itself.
abstract interface class TrackSearchRepository {
  /// Ids of the tracks whose title, artist, album or lyrics contain every
  /// word of [text], best match first.
  ///
  /// Words match whole words, ignoring case and accents; punctuation and
  /// search operators in [text] are plain characters. Empty when [text]
  /// has no words. Prefix matching and ranking are WI-023's.
  Future<List<MediaId>> search(String text);

  /// Builds the index again from the tracks, overrides and lyrics.
  ///
  /// Not needed in normal use; for repair, e.g. after a `VACUUM`.
  Future<void> rebuild();
}
