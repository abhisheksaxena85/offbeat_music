// A track's spectrum for the Studio visualizer (WI-059, ADR-011): made
// from the file by the Kotlin plugin (`Spectrum.kt`), read here. Pure Dart.

import 'dart:typed_data';

/// Makes a track's spectrum file (format [Spectrum.version]) at [path].
/// Throws [SpectrumCancelled] when [cancel] stopped it.
abstract interface class SpectrumSource {
  /// Answers the spectrum's frame count once the file is written.
  Future<int> make(Uri track, String path);

  /// Stops every spectrum being made or waiting to be.
  Future<void> cancel();
}

/// A [SpectrumSource.make] stopped by [SpectrumSource.cancel].
final class SpectrumCancelled implements Exception {
  const SpectrumCancelled();

  @override
  String toString() => 'SpectrumCancelled';
}

/// [frameCount] frames of [bands] values (0–255), [framesPerSecond] a
/// second: frame k measures the music from k/20 s to (k + 1)/20 s, low band
/// (40 Hz) first, high band (16 kHz) last, scaled so the track's loudest
/// band is 255.
final class Spectrum {
  Spectrum(this.frameCount, this.values)
    : assert(values.length == frameCount * bands);

  static const int version = 1;
  static const int bands = 24;
  static const int framesPerSecond = 20;

  /// `"OBSP"`, version, bands, frames per second, 0, frame count (u32 LE).
  static const int headerLength = 12;
  static const List<int> _magic = [0x4F, 0x42, 0x53, 0x50];

  final int frameCount;
  final Uint8List values;

  /// The length the spectrum covers.
  Duration get duration =>
      Duration(microseconds: frameCount * 1000000 ~/ framesPerSecond);

  /// Reads a spectrum file; null when it is not one of [version] (another
  /// format, an older version, cut short), so it is made again.
  static Spectrum? decode(Uint8List bytes) {
    if (bytes.length < headerLength) return null;
    for (var i = 0; i < _magic.length; i++) {
      if (bytes[i] != _magic[i]) return null;
    }
    if (bytes[4] != version ||
        bytes[5] != bands ||
        bytes[6] != framesPerSecond) {
      return null;
    }
    final count = ByteData.sublistView(
      bytes,
      8,
      12,
    ).getUint32(0, Endian.little);
    if (bytes.length != headerLength + count * bands) return null;
    return Spectrum(count, Uint8List.sublistView(bytes, headerLength));
  }

  /// The bands at [position] (0–1 each) into [out] (length [bands]), for an
  /// animation sampling at any rate: a frame's values sit at the middle of
  /// its twentieth of a second and are joined in a straight line to the
  /// next; before the first middle the first frame, after the last the last
  /// frame; no frames give zeros.
  void sample(Duration position, List<double> out) {
    assert(out.length == bands);
    if (frameCount == 0) {
      out.fillRange(0, bands, 0);
      return;
    }
    final at = position.inMicroseconds * framesPerSecond / 1000000 - 0.5;
    final int first;
    final double t;
    if (at <= 0) {
      first = 0;
      t = 0;
    } else if (at >= frameCount - 1) {
      first = frameCount - 1;
      t = 0;
    } else {
      first = at.floor();
      t = at - first;
    }
    final a = first * bands;
    if (t == 0) {
      for (var b = 0; b < bands; b++) {
        out[b] = values[a + b] / 255;
      }
      return;
    }
    final z = a + bands;
    for (var b = 0; b < bands; b++) {
      out[b] = (values[a + b] * (1 - t) + values[z + b] * t) / 255;
    }
  }
}
