// Fictional library data for domain tests (titles from the design's sample
// library; no real music).
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

final DateTime added = DateTime.utc(2026, 3, 14, 9, 30);
final DateTime modified = DateTime.utc(2026, 4, 2, 18, 5);

/// A track with every field set.
Track sampleTrack() => Track(
  id: MediaId.mediaStore(101),
  uri: 'content://media/external/audio/media/101',
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artistId: MediaId.mediaStore(7),
  album: 'Low Tide Radio',
  albumId: MediaId.mediaStore(31),
  albumArtist: 'Mira Solanke',
  genre: 'Indie',
  trackNumber: 3,
  discNumber: 1,
  year: 2025,
  duration: const Duration(minutes: 3, seconds: 42),
  folderPath: 'Music/Mira Solanke/Low Tide Radio',
  fileName: '03 Salt in the Wiring.flac',
  mimeType: 'audio/flac',
  sizeBytes: 82000000,
  bitrate: 2812000,
  sampleRate: 96000,
  bitsPerSample: 24,
  dateAdded: added,
  dateModified: modified,
);
