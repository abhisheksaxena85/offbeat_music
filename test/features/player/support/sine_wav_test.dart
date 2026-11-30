import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'sine_wav.dart';

Int16List samplesOf(Uint8List wav) {
  final data = ByteData.sublistView(wav);
  final count = data.getUint32(40, Endian.little) ~/ 2;
  return Int16List.fromList([
    for (var i = 0; i < count; i++) data.getInt16(44 + i * 2, Endian.little),
  ]);
}

String asciiAt(Uint8List bytes, int at, int length) =>
    String.fromCharCodes(bytes.sublist(at, at + length));

void main() {
  final sine = SplitSine();

  test('both files are 16-bit PCM mono WAV at 44.1 kHz', () {
    for (final wav in [sine.firstWav, sine.secondWav]) {
      final data = ByteData.sublistView(wav);
      expect(asciiAt(wav, 0, 4), 'RIFF');
      expect(data.getUint32(4, Endian.little), wav.length - 8);
      expect(asciiAt(wav, 8, 4), 'WAVE');
      expect(asciiAt(wav, 12, 4), 'fmt ');
      expect(data.getUint16(20, Endian.little), 1);
      expect(data.getUint16(22, Endian.little), 1);
      expect(data.getUint32(24, Endian.little), 44100);
      expect(data.getUint16(34, Endian.little), 16);
      expect(asciiAt(wav, 36, 4), 'data');
      expect(data.getUint32(40, Endian.little), wav.length - 44);
    }
  });

  test('the two files together are the whole wave, sample for sample', () {
    final joined = [...samplesOf(sine.firstWav), ...samplesOf(sine.secondWav)];
    expect(joined, sine.samples);
    expect(joined, hasLength(44100 * 3));
  });

  test('the join is as smooth as any other step of the wave', () {
    final s = sine.samples;
    var largestStep = 0;
    for (var n = 1; n < s.length; n++) {
      largestStep = max(largestStep, (s[n] - s[n - 1]).abs());
    }
    final joinStep = (s[sine.splitAt] - s[sine.splitAt - 1]).abs();
    expect(joinStep, lessThanOrEqualTo(largestStep));
  });

  test('the cut is on a peak, so a gap there would click', () {
    const peak = 0.5 * 32767;
    expect(sine.samples[sine.splitAt].abs(), greaterThan(0.95 * peak));
    expect(sine.splitAt, closeTo(44100 * 1.5, 100));
    expect(sine.firstLength + sine.secondLength, const Duration(seconds: 3));
  });
}
