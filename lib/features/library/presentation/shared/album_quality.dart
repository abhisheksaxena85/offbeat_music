import '../../domain/track.dart';

// Studio's quality badge on the Album (S-20 `B-S20-Album`, "FLAC 24-bit";
// WI-034): what an album's files are, from their format and bit depth or
// bitrate as the scan read them (WI-022). Pure Dart.

/// An audio file format the badge names.
enum AudioFormat {
  flac('FLAC', lossless: true),
  wav('WAV', lossless: true),
  aiff('AIFF', lossless: true),
  mp3('MP3'),
  // An MP4 audio file may hold AAC or ALAC; the MIME type cannot tell.
  m4a('M4A'),
  aac('AAC'),
  ogg('OGG'),
  opus('Opus'),
  wma('WMA');

  const AudioFormat(this.label, {this.lossless = false});

  /// The name the badge shows (not translated: format names).
  final String label;

  /// Lossless formats show their bit depth, lossy ones their bitrate.
  final bool lossless;

  /// The format of a MIME type as MediaStore reports it; null for one the
  /// badge does not name.
  static AudioFormat? ofMimeType(String? mimeType) =>
      switch (mimeType?.toLowerCase()) {
        'audio/flac' || 'audio/x-flac' => flac,
        'audio/wav' || 'audio/x-wav' || 'audio/wave' || 'audio/vnd.wave' => wav,
        'audio/aiff' || 'audio/x-aiff' => aiff,
        'audio/mpeg' || 'audio/mp3' || 'audio/mpeg3' => mp3,
        'audio/mp4' || 'audio/x-m4a' || 'audio/m4a' => m4a,
        'audio/aac' || 'audio/aacp' || 'audio/x-aac' => aac,
        'audio/ogg' || 'audio/vorbis' || 'application/ogg' => ogg,
        'audio/opus' => opus,
        'audio/x-ms-wma' => wma,
        _ => null,
      };
}

/// What an album's badge says: its [format] and, when every file agrees,
/// the [bitDepth] (lossless) or [kbps] (lossy).
final class AudioQuality {
  const AudioQuality(this.format, {this.bitDepth, this.kbps});

  final AudioFormat format;
  final int? bitDepth;
  final int? kbps;

  /// The quality of [tracks]: null when there are none, when any file's
  /// format is unknown, or when the files are not all one format. The bit
  /// depth (lossless) or the bitrate rounded to whole kbps (lossy) is given
  /// only when every file has the same one (a VBR album gives none).
  static AudioQuality? of(List<Track> tracks) {
    if (tracks.isEmpty) return null;
    final format = AudioFormat.ofMimeType(tracks.first.mimeType);
    if (format == null) return null;
    for (final track in tracks.skip(1)) {
      if (AudioFormat.ofMimeType(track.mimeType) != format) return null;
    }
    int? shared(int? Function(Track track) of) {
      final first = of(tracks.first);
      if (first == null || first <= 0) return null;
      return tracks.every((t) => of(t) == first) ? first : null;
    }

    return format.lossless
        ? AudioQuality(format, bitDepth: shared((t) => t.bitsPerSample))
        : AudioQuality(
            format,
            kbps: shared((t) {
              final bitrate = t.bitrate;
              return bitrate == null ? null : (bitrate / 1000).round();
            }),
          );
  }

  @override
  bool operator ==(Object other) =>
      other is AudioQuality &&
      other.format == format &&
      other.bitDepth == bitDepth &&
      other.kbps == kbps;

  @override
  int get hashCode => Object.hash(format, bitDepth, kbps);

  @override
  String toString() => 'AudioQuality(${format.label}, $bitDepth bit, $kbps)';
}
