import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../domain/lyrics_cache_entry.dart';
import '../domain/lyrics_cache_repository.dart';
import '../domain/media_id.dart';
import '../domain/track_repository.dart';
import 'drift_lyrics_cache_repository.dart';
import 'library_providers.dart';
import 'source/music_source.dart';
import 'source/scan_providers.dart';

part 'track_lyrics.g.dart';

// A track's lyrics for the screens that show them (WI-036: Studio's lyric
// line on Now Playing; WI-037: the Lyrics sheet): read once from the file
// through the music source (ADR-005) and kept in `lyrics_cache`, which also
// feeds lyric search (WI-020 triggers).

/// A track's lyrics: what kind and the text (LRC source for synced).
typedef TrackLyrics = ({LyricsKind kind, String text});

/// Reads a track's lyrics: from the cache while the track's file has not
/// changed since they were read, else from the file, then caches them
/// (also "none", so a file without lyrics is not opened again).
final class TrackLyricsReader {
  TrackLyricsReader({
    required this._cache,
    required this._tracks,
    required this._source,
    this._clock = DateTime.now,
  });

  final LyricsCacheRepository _cache;
  final TrackRepository _tracks;
  final MusicSource _source;
  final DateTime Function() _clock;

  static const TrackLyrics none = (kind: LyricsKind.none, text: '');

  /// [trackId]'s lyrics; none for a track the library does not have.
  Future<TrackLyrics> read(MediaId trackId) async {
    final track = await _tracks.byId(trackId);
    if (track == null) return none;
    final cached = await _cache.forTrack(trackId);
    if (cached != null &&
        !cached.trackModifiedAt.isBefore(track.dateModified)) {
      return (kind: cached.kind, text: cached.text);
    }
    final found = await _source.lyrics(trackId);
    await _cache.save(
      LyricsCacheEntry(
        trackId: trackId,
        kind: found.kind,
        text: found.text,
        trackModifiedAt: track.dateModified,
        cachedAt: _clock(),
      ),
    );
    return (kind: found.kind, text: found.text);
  }
}

@Riverpod(keepAlive: true)
TrackLyricsReader trackLyricsReader(Ref ref) => TrackLyricsReader(
  cache: DriftLyricsCacheRepository(ref.watch(appDatabaseProvider)),
  tracks: ref.watch(trackRepositoryProvider),
  source: ref.watch(musicSourceProvider),
);

/// [trackId]'s lyrics (read once per track while listened to).
@riverpod
Future<TrackLyrics> trackLyrics(Ref ref, MediaId trackId) =>
    ref.watch(trackLyricsReaderProvider).read(trackId);
