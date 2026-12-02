// WI-042 AC1: gain → volume conversion with clipping protection.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';
import 'package:offbeat_music/features/player/domain/loudness.dart';

void main() {
  test('no tags, or no gain, plays unchanged', () {
    expect(Loudness.of(null), NormalisedGain.unity);
    expect(Loudness.of(ReplayGain.none), NormalisedGain.unity);
    expect(Loudness.of(const ReplayGain(trackPeak: 0.5)), NormalisedGain.unity);
  });

  test('a negative gain turns the volume down', () {
    final gain = Loudness.of(const ReplayGain(trackGainDb: -6.0206));
    expect(gain.volume, closeTo(0.5, 1e-4));
    expect(gain.boostDb, 0);
    expect(
      Loudness.of(const ReplayGain(trackGainDb: -20)).volume,
      closeTo(0.1, 1e-12),
    );
  });

  test('0 dB is unity', () {
    expect(Loudness.of(const ReplayGain(trackGainDb: 0)), NormalisedGain.unity);
  });

  test('a positive gain becomes a loudness-enhancer boost, volume full', () {
    final gain = Loudness.of(const ReplayGain(trackGainDb: 4));
    expect(gain.volume, 1);
    expect(gain.boostDb, closeTo(4, 1e-9));
  });

  group('clipping protection', () {
    test('a boost stops where the peak reaches full scale', () {
      // Peak 0.8: at most 1/0.8 = +1.94 dB, whatever the tag asks.
      final gain = Loudness.of(
        const ReplayGain(trackGainDb: 6, trackPeak: 0.8),
      );
      expect(gain.volume, 1);
      expect(gain.boostDb, closeTo(ReplayGain.dbOf(1 / 0.8), 1e-9));
    });

    test('a boost within the headroom is kept as tagged', () {
      final gain = Loudness.of(
        const ReplayGain(trackGainDb: 1, trackPeak: 0.5),
      );
      expect(gain.boostDb, closeTo(1, 1e-9));
    });

    test('a song already at full scale gets no boost', () {
      expect(
        Loudness.of(const ReplayGain(trackGainDb: 3, trackPeak: 1)),
        NormalisedGain.unity,
      );
    });

    test('a peak above full scale (float files) turns the volume down', () {
      // -1 dB alone would still clip a 1.5 peak: down to 1/1.5.
      final gain = Loudness.of(
        const ReplayGain(trackGainDb: -1, trackPeak: 1.5),
      );
      expect(gain.volume, closeTo(1 / 1.5, 1e-12));
      expect(gain.boostDb, 0);
    });

    test('peak × gain never exceeds 1.0', () {
      for (final db in [-12.0, -3.0, 0.0, 2.0, 9.0]) {
        for (final peak in [0.1, 0.5, 0.9, 1.0, 1.2]) {
          final gain = Loudness.of(
            ReplayGain(trackGainDb: db, trackPeak: peak),
          );
          final linear = gain.volume * ReplayGain.linearOf(gain.boostDb);
          expect(
            peak * linear,
            lessThanOrEqualTo(1 + 1e-9),
            reason: '$db/$peak',
          );
        }
      }
    });

    test('without a peak a boost is capped at 12 dB', () {
      expect(
        Loudness.of(const ReplayGain(trackGainDb: 30)).boostDb,
        Loudness.maxBoostDb,
      );
    });

    test('a broken tag cannot silence a song', () {
      expect(
        Loudness.of(const ReplayGain(trackGainDb: -50)).volume,
        Loudness.minVolume,
      );
    });
  });

  group('track or album gain', () {
    const both = ReplayGain(
      trackGainDb: -4,
      trackPeak: 0.9,
      albumGainDb: -8,
      albumPeak: 0.99,
    );

    test('the track gain by default', () {
      expect(Loudness.of(both).volume, closeTo(ReplayGain.linearOf(-4), 1e-12));
    });

    test('the album gain when an album plays in order', () {
      expect(
        Loudness.of(both, preferAlbum: true).volume,
        closeTo(ReplayGain.linearOf(-8), 1e-12),
      );
    });

    test('the other one, with its own peak, when one is missing', () {
      // +9 dB asked, the album peak 0.5 allows +6.02 dB.
      const albumOnly = ReplayGain(albumGainDb: 9, albumPeak: 0.5);
      expect(Loudness.of(albumOnly).boostDb, closeTo(ReplayGain.dbOf(2), 1e-9));
      const trackOnly = ReplayGain(trackGainDb: -2);
      expect(
        Loudness.of(trackOnly, preferAlbum: true).volume,
        closeTo(ReplayGain.linearOf(-2), 1e-12),
      );
    });
  });
}
