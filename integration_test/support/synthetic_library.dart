// WI-052: a synthetic library of fictional tracks (10 000 by default) for
// tests and profiling, and a MusicSource that delivers it to the real
// scanner. Deterministic: the same count always gives the same tracks.
//
// Shape (as a large personal library): 10 tracks per album, 5 albums per
// artist (10 000 tracks → 1 000 albums by 200 artists), 12 genres, years
// 1971–2026, durations 2:00–7:59, five formats, one folder per album under
// `Music/<artist>/<album>`. Every 25th album is a compilation (album artist
// "Various Artists", each track by another artist); titles are made of a
// word list (with some accented and non-Latin words), so search has real
// prefix and fuzzy matches. No audio, no pictures: the source delivers no
// artwork and no lyrics, so a scan measures the Dart side only (mapping,
// collections, storage, search index).
//
// The phone version of this library (real tagged audio files) is
// `test/features/library/data/source/device/make_scan_audio.py --count
// 10000` (WI-022).
import 'dart:async';
import 'dart:typed_data';

import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

/// Tracks in the default synthetic library.
const int syntheticLibrarySize = 10000;

/// Ids: tracks `1…count`, artists from [_artistIdBase], albums from
/// [_albumIdBase] (as MediaStore's separate id spaces).
const int _artistIdBase = 1000000;
const int _albumIdBase = 2000000;

const List<String> _words = [
  'salt',
  'harbour',
  'ember',
  'static',
  'drift',
  'lantern',
  'rain',
  'copper',
  'velvet',
  'arcade',
  'zephyr',
  'quay',
  'tide',
  'radio',
  'midnight',
  'paper',
  'glass',
  'summer',
  'monsoon',
  'kettle',
  'window',
  'sunlight',
  'marine',
  'quiet',
  'hours',
  'small',
  'loose',
  'change',
  'tin',
  'roof',
  'chai',
  'night',
  'bus',
  'second',
  'letters',
  'moons',
  'elevator',
  'field',
  'demo',
  'café',
  'señal',
  'brücke',
  'बारिश',
  'நிலா',
  'orbit',
  'harvest',
  'neon',
  'cinder',
];

const List<String> _genres = [
  'Indie',
  'Jazz',
  'Ambient',
  'Folk',
  'Electronic',
  'Hip-Hop',
  'Classical',
  'Rock',
  'Soul',
  'Bollywood',
  'Dub',
  'Pop',
];

const List<(String mime, String extension, int bitrate)> _formats = [
  ('audio/mpeg', 'mp3', 320000),
  ('audio/flac', 'flac', 950000),
  ('audio/mp4', 'm4a', 256000),
  ('audio/ogg', 'ogg', 192000),
  ('audio/mpeg', 'mp3', 192000),
];

String _phrase(int seed, int words) => [
  for (var i = 0; i < words; i++)
    _words[(seed * 7 + i * 13 + seed ~/ 3) % _words.length],
].join(' ');

String _capitalised(String phrase) =>
    phrase[0].toUpperCase() + phrase.substring(1);

/// The artist's name for artist number [artist] (0-based).
String syntheticArtistName(int artist) =>
    '${_capitalised(_phrase(artist * 11 + 3, 2))} $artist';

/// The album's name for album number [album] (0-based).
String syntheticAlbumName(int album) =>
    '${_capitalised(_phrase(album * 5 + 1, 2))} $album';

/// Track number [index] (0-based) of a synthetic library.
Track syntheticTrack(int index) {
  final album = index ~/ 10;
  final compilation = album % 25 == 24;
  final albumArtist = album ~/ 5;
  final artist = compilation ? (index * 37) % (album ~/ 5 + 1) : albumArtist;
  final (mime, extension, bitrate) = _formats[album % _formats.length];
  final number = index % 10 + 1;
  // Added over five years, newest last; some files edited later.
  final added = DateTime.utc(2021, 1, 1).add(Duration(hours: index * 4));
  final modified = index % 9 == 0 ? added.add(const Duration(days: 30)) : added;
  final seconds = 120 + (index * 53) % 360;
  final title = _capitalised(_phrase(index, 1 + index % 4));
  final albumName = syntheticAlbumName(album);
  final artistName = syntheticArtistName(artist);
  final albumArtistName = compilation
      ? 'Various Artists'
      : syntheticArtistName(albumArtist);
  final folder =
      'external_primary/Music/${syntheticArtistName(albumArtist)}/$albumName';
  final fileName = '${number.toString().padLeft(2, '0')} $title.$extension';
  return Track(
    id: MediaId.mediaStore(index + 1),
    uri: 'content://media/external/audio/media/${index + 1}',
    title: index % 7 == 0 ? '$title (No. $index)' : title,
    artist: artistName,
    artistId: MediaId.mediaStore(_artistIdBase + artist),
    album: albumName,
    albumId: MediaId.mediaStore(_albumIdBase + album),
    albumArtist: albumArtistName,
    genre: _genres[(album * 7) % _genres.length],
    trackNumber: number,
    discNumber: album % 10 == 3 && number > 5 ? 2 : 1,
    year: 1971 + album % 56,
    duration: Duration(seconds: seconds),
    folderPath: folder,
    fileName: fileName,
    mimeType: mime,
    sizeBytes: seconds * bitrate ~/ 8,
    bitrate: bitrate,
    sampleRate: album % 3 == 0 ? 48000 : 44100,
    bitsPerSample: extension == 'flac' ? 24 : null,
    dateAdded: added,
    dateModified: modified,
  );
}

/// A synthetic library of [count] tracks ([syntheticLibrarySize] by
/// default), in id order.
List<Track> syntheticTracks([int count = syntheticLibrarySize]) => [
  for (var i = 0; i < count; i++) syntheticTrack(i),
];

/// A [MusicSource] holding a synthetic library: access granted, every
/// track readable, no artwork and no lyrics. Follows the `MusicSource.scan`
/// contract: the tracks [ScanBaseline.needsRead] wants, in batches of
/// [batchSize], then one [SourceScanEnd] listing every track.
final class SyntheticMusicSource implements MusicSource {
  SyntheticMusicSource({
    int count = syntheticLibrarySize,
    this.batchSize = 500,
    this.access = MusicAccess.granted,
  }) : assert(batchSize > 0),
       tracks = List.unmodifiable(syntheticTracks(count));

  /// The library, in id order.
  final List<Track> tracks;

  final int batchSize;

  /// What [checkAccess] and [requestAccess] report.
  MusicAccess access;

  @override
  Future<MusicAccess> checkAccess() async => access;

  @override
  Future<MusicAccess> requestAccess() async => access;

  @override
  Future<bool> openSettings() async => false;

  @override
  Stream<MusicSourceEvent> scan({ScanBaseline? baseline}) async* {
    if (!access.canRead) {
      throw const MusicSourceException('No access to the music library');
    }
    final base = baseline ?? ScanBaseline.empty;
    final selected = [
      for (final track in tracks)
        if (base.needsRead(track.id, track.dateModified)) track,
    ];
    for (var start = 0; start < selected.length; start += batchSize) {
      final end = start + batchSize < selected.length
          ? start + batchSize
          : selected.length;
      yield SourceTracks(selected.sublist(start, end), total: selected.length);
    }
    yield SourceScanEnd(tracks.map((t) => t.id));
  }

  @override
  Future<Uint8List?> artwork(MediaId trackId, ArtworkSize size) async => null;

  @override
  Future<SourceLyrics> lyrics(MediaId trackId) async => SourceLyrics.none;
}
