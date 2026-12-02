import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';

void main() {
  group('parseGainDb', () {
    test('reads the forms tag writers use', () {
      expect(ReplayGain.parseGainDb('-6.54 dB'), -6.54);
      expect(ReplayGain.parseGainDb('+1.20 dB'), 1.2);
      expect(ReplayGain.parseGainDb('  -7.1db'), -7.1);
      expect(ReplayGain.parseGainDb('-6.54'), -6.54);
      expect(ReplayGain.parseGainDb('-6,54 dB'), -6.54);
      expect(ReplayGain.parseGainDb('0 dB'), 0);
      expect(ReplayGain.parseGainDb('.5 dB'), 0.5);
    });

    test('rejects text that is not a gain or is out of range', () {
      expect(ReplayGain.parseGainDb(null), isNull);
      expect(ReplayGain.parseGainDb(''), isNull);
      expect(ReplayGain.parseGainDb('dB'), isNull);
      expect(ReplayGain.parseGainDb('loud'), isNull);
      expect(ReplayGain.parseGainDb('-80 dB'), isNull);
      expect(ReplayGain.parseGainDb('+52 dB'), isNull);
    });
  });

  group('parsePeak', () {
    test('reads a linear peak', () {
      expect(ReplayGain.parsePeak('0.988'), 0.988);
      expect(ReplayGain.parsePeak('1.000000'), 1.0);
      expect(ReplayGain.parsePeak('1.3'), 1.3);
    });

    test('rejects zero, negative, huge or no number', () {
      expect(ReplayGain.parsePeak('0'), isNull);
      expect(ReplayGain.parsePeak('-0.5'), isNull);
      expect(ReplayGain.parsePeak('11'), isNull);
      expect(ReplayGain.parsePeak('peak'), isNull);
      expect(ReplayGain.parsePeak(null), isNull);
    });
  });

  group('parseR128GainDb', () {
    test('Q7.8 towards -23 LUFS, given towards -18 LUFS', () {
      expect(ReplayGain.parseR128GainDb('0'), 5);
      expect(ReplayGain.parseR128GainDb('-2560'), -5); // -10 dB + 5.
      expect(ReplayGain.parseR128GainDb(' 256 '), 6);
    });

    test('rejects decimals and text', () {
      expect(ReplayGain.parseR128GainDb('-3.5'), isNull);
      expect(ReplayGain.parseR128GainDb('x'), isNull);
      expect(ReplayGain.parseR128GainDb(null), isNull);
    });
  });

  group('fromTags', () {
    test('reads every key; ReplayGain text wins over R128', () {
      expect(
        ReplayGain.fromTags({
          'trackGain': '-6.5 dB',
          'trackPeak': '0.9',
          'albumGain': '-7 dB',
          'albumPeak': '0.95',
          'r128TrackGain': '0',
        }),
        const ReplayGain(
          trackGainDb: -6.5,
          trackPeak: 0.9,
          albumGainDb: -7,
          albumPeak: 0.95,
        ),
      );
    });

    test('Opus files: R128 gains alone', () {
      expect(
        ReplayGain.fromTags({'r128TrackGain': '-1280', 'r128AlbumGain': '0'}),
        const ReplayGain(trackGainDb: 0, albumGainDb: 5),
      );
    });

    test('nothing readable is none', () {
      expect(ReplayGain.fromTags({}), same(ReplayGain.none));
      expect(ReplayGain.fromTags({'trackGain': 'x'}), same(ReplayGain.none));
      expect(ReplayGain.none.isEmpty, isTrue);
      expect(const ReplayGain(trackPeak: 0.9).isEmpty, isTrue);
    });
  });

  test('linearOf and dbOf convert both ways', () {
    expect(ReplayGain.linearOf(0), 1);
    expect(ReplayGain.linearOf(-20), closeTo(0.1, 1e-12));
    expect(ReplayGain.linearOf(6.0206), closeTo(2, 1e-4));
    expect(ReplayGain.dbOf(0.5), closeTo(-6.0206, 1e-4));
    expect(ReplayGain.dbOf(ReplayGain.linearOf(-3.3)), closeTo(-3.3, 1e-12));
  });
}
