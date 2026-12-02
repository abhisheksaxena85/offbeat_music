import 'dart:math' as math;

/// The ReplayGain values a file's tags carry (WI-042): how far to turn the
/// song (track gain) or its album (album gain) up or down, in decibels, so
/// that every song plays at a similar loudness, and the loudest sample of
/// each (peak, 1.0 = full scale), which says how far it may be turned up
/// before it clips.
///
/// Read by the library scan from the file's tags (ID3 `TXXX:REPLAYGAIN_*`,
/// Vorbis / FLAC comments, MP4 `----:com.apple.iTunes:replaygain_*`, Opus
/// `R128_*_GAIN`); applied by the player while "Normalise volume" is on
/// (`Loudness`). Each value is null when the file has no (readable) tag
/// for it.
final class ReplayGain {
  const ReplayGain({
    this.trackGainDb,
    this.trackPeak,
    this.albumGainDb,
    this.albumPeak,
  });

  /// No tag at all.
  static const none = ReplayGain();

  final double? trackGainDb;
  final double? trackPeak;
  final double? albumGainDb;
  final double? albumPeak;

  /// Whether no gain is known (peaks alone change nothing).
  bool get isEmpty => trackGainDb == null && albumGainDb == null;

  /// The largest gain a tag may give; anything beyond is a broken tag. The
  /// ReplayGain 2.0 range of real files stays well inside it.
  static const maxGainDb = 51.0;

  /// The largest peak a tag may give (a float file may peak above 1.0).
  static const maxPeak = 10.0;

  /// The gain in a ReplayGain text tag, e.g. `-6.54 dB`, `+1.2 dB`, `-6.54`
  /// (unit and case ignored, a decimal comma taken); null when it is not a
  /// number within ±[maxGainDb].
  static double? parseGainDb(String? text) {
    final value = _leadingNumber(text);
    if (value == null || value.abs() > maxGainDb) return null;
    return value;
  }

  /// The peak in a ReplayGain text tag, e.g. `0.988`, as a linear amplitude
  /// (1.0 = full scale); null when it is not a number above 0 and at most
  /// [maxPeak].
  static double? parsePeak(String? text) {
    final value = _leadingNumber(text);
    if (value == null || value <= 0 || value > maxPeak) return null;
    return value;
  }

  /// The gain in an Opus `R128_TRACK_GAIN` / `R128_ALBUM_GAIN` tag: a whole
  /// number of 1/256 dB towards −23 LUFS (RFC 7845 §5.2.1), given here in
  /// ReplayGain terms (−18 LUFS, so 5 dB louder). Null when it is not a
  /// whole number or out of range.
  static double? parseR128GainDb(String? text) {
    final value = int.tryParse(text?.trim() ?? '');
    if (value == null) return null;
    final db = value / 256 + r128ToReplayGainDb;
    return db.abs() > maxGainDb ? null : db;
  }

  /// ReplayGain 2.0 aims at −18 LUFS, EBU R128 (Opus) at −23 LUFS.
  static const r128ToReplayGainDb = 5.0;

  /// The values in the raw tag texts a source read from a file, keyed
  /// `trackGain`, `trackPeak`, `albumGain`, `albumPeak` (ReplayGain text)
  /// and `r128TrackGain`, `r128AlbumGain` (Opus); a ReplayGain gain wins
  /// over an R128 one. Values that cannot be read are left out; [none] when
  /// nothing can be read.
  static ReplayGain fromTags(Map<String, String?> tags) {
    final gain = ReplayGain(
      trackGainDb:
          parseGainDb(tags['trackGain']) ??
          parseR128GainDb(tags['r128TrackGain']),
      trackPeak: parsePeak(tags['trackPeak']),
      albumGainDb:
          parseGainDb(tags['albumGain']) ??
          parseR128GainDb(tags['r128AlbumGain']),
      albumPeak: parsePeak(tags['albumPeak']),
    );
    return gain == none ? none : gain;
  }

  // A signed decimal number at the start of [text] (after spaces).
  static double? _leadingNumber(String? text) {
    if (text == null) return null;
    final match = _number.firstMatch(text.trim());
    if (match == null) return null;
    final value = double.tryParse(match.group(0)!.replaceAll(',', '.'));
    return value == null || value.isNaN || value.isInfinite ? null : value;
  }

  static final RegExp _number = RegExp(r'^[+-]?(\d+([.,]\d*)?|[.,]\d+)');

  /// The linear factor for [db] decibels (0 dB = 1.0).
  static double linearOf(double db) => math.pow(10, db / 20).toDouble();

  /// The decibels of the linear factor [linear] (> 0).
  static double dbOf(double linear) => 20 * math.log(linear) / math.ln10;

  @override
  bool operator ==(Object other) =>
      other is ReplayGain &&
      other.trackGainDb == trackGainDb &&
      other.trackPeak == trackPeak &&
      other.albumGainDb == albumGainDb &&
      other.albumPeak == albumPeak;

  @override
  int get hashCode =>
      Object.hash(trackGainDb, trackPeak, albumGainDb, albumPeak);

  @override
  String toString() =>
      'ReplayGain(track: $trackGainDb dB / $trackPeak, '
      'album: $albumGainDb dB / $albumPeak)';
}
