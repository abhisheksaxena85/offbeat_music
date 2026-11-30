// Search samples on top of the seeded library (WI-023, AC2), after the
// Results artboard: the query "low tide" finds the album "Low Tide Radio",
// its title track, and a lyric line "Low tide radio, play it slow".
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';

import '../library/data/seeded_library.dart';

/// Lyrics added by [addSearchSamples], by (album, track).
final Map<(int, int), String> sampleLyrics = {
  // Synced: the phrase on one line (an "In the lyrics" match).
  (5, 3):
      '[ar:Mira Solanke]\n[00:12.00]Salt in the wiring\n'
      '[00:15.50]Low tide radio, play it slow\n[00:42.17]Quiet line',
  // Plain: both words on one line, apart.
  (7, 1): 'Kettle on the stove\nthe tide is low tonight',
  // The words on two lines: no lyric match.
  (8, 8): 'Low\ntide',
  // A track on the album "Low Tide Radio": already a song match.
  (0, 5): 'low tide all day',
};

/// Title given to track 0/2: the album's title track.
const String titleTrack = 'Low Tide Radio';

/// Title given to track 3/0: an exact match for "glass", while the album
/// "Glass Elevator" only starts with it.
const String exactSong = 'Glass';

/// Adds [sampleLyrics] and the two title edits to a seeded library.
Future<void> addSearchSamples(AppDatabase db) async {
  final at = DateTime.utc(2026, 6, 1);
  for (final MapEntry(key: (album, n), value: text) in sampleLyrics.entries) {
    await db
        .into(db.lyricsCache)
        .insert(
          LyricsCacheCompanion.insert(
            trackId: seedTrackId(album, n).value,
            kind: text.startsWith('[') ? 'synced' : 'plain',
            lyricsText: text,
            trackModifiedAt: seedTrack(album, n).dateModified,
            cachedAt: at,
          ),
        );
  }
  final tracks = DriftTrackRepository(db);
  for (final (album, n, title) in [(0, 2, titleTrack), (3, 0, exactSong)]) {
    await tracks.saveOverride(
      TagOverride(trackId: seedTrackId(album, n), title: title, updatedAt: at),
    );
  }
}
