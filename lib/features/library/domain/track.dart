import 'media_id.dart';
import 'replay_gain.dart';

/// One playable song in the library (S-20, S-21, S-30, S-54).
///
/// Values come from the music source; tag edits (S-53) are applied on top by
/// `TagOverride.applyTo` when a track is read, never written to the file
/// (ADR-005).
final class Track {
  const Track({
    required this.id,
    required this.uri,
    required this.title,
    required this.artist,
    required this.artistId,
    required this.album,
    required this.albumId,
    required this.duration,
    required this.dateAdded,
    required this.dateModified,
    this.albumArtist,
    this.genre,
    this.trackNumber,
    this.discNumber,
    this.year,
    this.folderPath,
    this.fileName,
    this.mimeType,
    this.sizeBytes,
    this.bitrate,
    this.sampleRate,
    this.bitsPerSample,
    this.artworkPath,
    this.replayGain = ReplayGain.none,
  });

  final MediaId id;

  /// Where the player reads the audio (a `content://` URI on Android).
  final String uri;

  final String title;

  /// Display artist of the track.
  final String artist;
  final MediaId artistId;

  final String album;
  final MediaId albumId;

  /// Album artist tag, when it differs from [artist].
  final String? albumArtist;

  /// Genre tag, as written in the file (genres are keyed by name).
  final String? genre;

  final int? trackNumber;
  final int? discNumber;
  final int? year;
  final Duration duration;

  /// Folder on its storage volume, volume name first, in the form
  /// `Folder.path` uses (e.g. `external_primary/Music/Mira Solanke/Low Tide
  /// Radio`).
  final String? folderPath;
  final String? fileName;

  /// e.g. `audio/flac` (S-54 "Format").
  final String? mimeType;
  final int? sizeBytes;

  /// Bits per second.
  final int? bitrate;

  /// Hertz.
  final int? sampleRate;
  final int? bitsPerSample;

  /// When the source first indexed the file.
  final DateTime dateAdded;

  /// When the file last changed; used to tell stale caches apart.
  final DateTime dateModified;

  /// Artwork chosen in the tag editor; null means the album's artwork from
  /// the source.
  final String? artworkPath;

  /// The file's ReplayGain tags (WI-042), read by the scan;
  /// [ReplayGain.none] when it has none or they were not read yet.
  final ReplayGain replayGain;

  /// A copy with the given values replaced. Null keeps the current value.
  Track copyWith({
    MediaId? id,
    String? uri,
    String? title,
    String? artist,
    MediaId? artistId,
    String? album,
    MediaId? albumId,
    String? albumArtist,
    String? genre,
    int? trackNumber,
    int? discNumber,
    int? year,
    Duration? duration,
    String? folderPath,
    String? fileName,
    String? mimeType,
    int? sizeBytes,
    int? bitrate,
    int? sampleRate,
    int? bitsPerSample,
    DateTime? dateAdded,
    DateTime? dateModified,
    String? artworkPath,
    ReplayGain? replayGain,
  }) {
    return Track(
      id: id ?? this.id,
      uri: uri ?? this.uri,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      artistId: artistId ?? this.artistId,
      album: album ?? this.album,
      albumId: albumId ?? this.albumId,
      albumArtist: albumArtist ?? this.albumArtist,
      genre: genre ?? this.genre,
      trackNumber: trackNumber ?? this.trackNumber,
      discNumber: discNumber ?? this.discNumber,
      year: year ?? this.year,
      duration: duration ?? this.duration,
      folderPath: folderPath ?? this.folderPath,
      fileName: fileName ?? this.fileName,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      bitrate: bitrate ?? this.bitrate,
      sampleRate: sampleRate ?? this.sampleRate,
      bitsPerSample: bitsPerSample ?? this.bitsPerSample,
      dateAdded: dateAdded ?? this.dateAdded,
      dateModified: dateModified ?? this.dateModified,
      artworkPath: artworkPath ?? this.artworkPath,
      replayGain: replayGain ?? this.replayGain,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Track &&
      other.id == id &&
      other.uri == uri &&
      other.title == title &&
      other.artist == artist &&
      other.artistId == artistId &&
      other.album == album &&
      other.albumId == albumId &&
      other.albumArtist == albumArtist &&
      other.genre == genre &&
      other.trackNumber == trackNumber &&
      other.discNumber == discNumber &&
      other.year == year &&
      other.duration == duration &&
      other.folderPath == folderPath &&
      other.fileName == fileName &&
      other.mimeType == mimeType &&
      other.sizeBytes == sizeBytes &&
      other.bitrate == bitrate &&
      other.sampleRate == sampleRate &&
      other.bitsPerSample == bitsPerSample &&
      other.dateAdded == dateAdded &&
      other.dateModified == dateModified &&
      other.artworkPath == artworkPath &&
      other.replayGain == replayGain;

  @override
  int get hashCode => Object.hashAll([
    id,
    uri,
    title,
    artist,
    artistId,
    album,
    albumId,
    albumArtist,
    genre,
    trackNumber,
    discNumber,
    year,
    duration,
    folderPath,
    fileName,
    mimeType,
    sizeBytes,
    bitrate,
    sampleRate,
    bitsPerSample,
    dateAdded,
    dateModified,
    artworkPath,
    replayGain,
  ]);

  @override
  String toString() => 'Track($id, "$title" by $artist)';
}
