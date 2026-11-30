import 'dart:math';
import 'dart:typed_data';

/// Test audio for the gapless check (WI-024 AC3): one continuous sine wave
/// cut in two WAV files. Generated, never real music.
///
/// The cut is a quarter period after a whole number of cycles, so it falls
/// on a peak, not a zero crossing: any gap, overlap or lost sample at the
/// join is a step from full level, which clicks.
final class SplitSine {
  SplitSine({
    this.hz = 440,
    this.sampleRate = 44100,
    this.seconds = 3,
    this.amplitude = 0.5,
  }) : samples = _sine(hz, sampleRate, sampleRate * seconds, amplitude) {
    final whole = (sampleRate * seconds / 2 / sampleRate * hz).floor();
    splitAt = ((whole + 0.25) * sampleRate / hz).round();
  }

  final double hz;
  final int sampleRate;
  final int seconds;
  final double amplitude;

  /// The whole wave, 16-bit mono.
  final Int16List samples;

  /// Index of the first sample of the second file.
  late final int splitAt;

  Int16List get firstSamples => Int16List.sublistView(samples, 0, splitAt);
  Int16List get secondSamples => Int16List.sublistView(samples, splitAt);

  Duration get firstLength => _length(splitAt);
  Duration get secondLength => _length(samples.length - splitAt);

  Uint8List get firstWav => wavOf(firstSamples, sampleRate);
  Uint8List get secondWav => wavOf(secondSamples, sampleRate);

  Duration _length(int count) =>
      Duration(microseconds: (count * 1000000 / sampleRate).round());

  static Int16List _sine(double hz, int rate, int count, double amplitude) {
    final out = Int16List(count);
    for (var n = 0; n < count; n++) {
      out[n] = (amplitude * 32767 * sin(2 * pi * hz * n / rate)).round();
    }
    return out;
  }
}

/// A 16-bit PCM mono WAV file holding [samples].
Uint8List wavOf(Int16List samples, int sampleRate) {
  final dataBytes = samples.length * 2;
  final out = ByteData(44 + dataBytes);
  void ascii(int at, String text) {
    for (var i = 0; i < text.length; i++) {
      out.setUint8(at + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  out.setUint32(4, 36 + dataBytes, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  out.setUint32(16, 16, Endian.little); // fmt chunk size
  out.setUint16(20, 1, Endian.little); // PCM
  out.setUint16(22, 1, Endian.little); // mono
  out.setUint32(24, sampleRate, Endian.little);
  out.setUint32(28, sampleRate * 2, Endian.little); // bytes per second
  out.setUint16(32, 2, Endian.little); // block align
  out.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  out.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    out.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  return out.buffer.asUint8List();
}
