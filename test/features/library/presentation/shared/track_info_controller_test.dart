// WI-046 session 1: how Track info (S-54, `B-S54-TrackInfo`) writes a
// song's details: Format with bit depth and sample rate, Bitrate, Size,
// Location by folder, ReplayGain (WI-042), the credits the tags give, and
// the listening lines; values the library does not know are left out.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_info_controller.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

final l10n = AppLocalizationsEn();

/// The artboard's song: FLAC, 24-bit / 96 kHz, 2,812 kbps, 3:42, 78.2 MB.
Track artboardTrack({
  String? folderPath = 'external_primary/Music/Mira Solanke/Low Tide Radio',
  String? fileName = 'salt-in-the-wiring.flac',
  String? mimeType = 'audio/flac',
  int? bitsPerSample = 24,
  int? sampleRate = 96000,
  int? bitrate = 2812000,
  int? sizeBytes = 78200000,
  ReplayGain replayGain = ReplayGain.none,
  String? albumArtist,
  String? genre = 'Indie',
  int? trackNumber = 3,
  int? discNumber,
  int? year = 2025,
}) => Track(
  id: MediaId.mediaStore(101),
  uri: 'content://media/external/audio/media/101',
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artistId: MediaId.mediaStore(7),
  album: 'Low Tide Radio',
  albumId: MediaId.mediaStore(31),
  albumArtist: albumArtist,
  genre: genre,
  trackNumber: trackNumber,
  discNumber: discNumber,
  year: year,
  duration: const Duration(minutes: 3, seconds: 42),
  folderPath: folderPath,
  fileName: fileName,
  mimeType: mimeType,
  sizeBytes: sizeBytes,
  bitrate: bitrate,
  sampleRate: sampleRate,
  bitsPerSample: bitsPerSample,
  replayGain: replayGain,
  dateAdded: DateTime(2025, 3, 2, 10),
  dateModified: DateTime(2025, 3, 2, 10),
);

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final today = DateTime(2026, 12, 2);

  test('the artboard\'s song reads as drawn', () {
    final data = TrackInfoViewData.of(
      artboardTrack(),
      plays: 42,
      lastPlayed: DateTime(2026, 12, 2, 21, 42),
      today: today,
      l10n: l10n,
    );
    expect(data.title, 'Salt in the Wiring');
    expect(data.subtitle, 'Mira Solanke, Low Tide Radio');
    expect(data.file, const [
      TrackInfoEntry('Format', 'FLAC, 24-bit / 96 kHz'),
      TrackInfoEntry('Bitrate', '2,812 kbps'),
      TrackInfoEntry('Length', '3:42'),
      TrackInfoEntry('Size', '78.2 MB'),
      TrackInfoEntry(
        'Location',
        'Music / Mira Solanke / Low Tide Radio / salt-in-the-wiring.flac',
      ),
    ]);
    expect(data.credits, const [
      TrackInfoEntry('Genre', 'Indie'),
      TrackInfoEntry('Track', '3'),
      TrackInfoEntry('Released', '2025'),
    ]);
    expect(data.listening, const [
      TrackInfoEntry('Plays', '42'),
      TrackInfoEntry('Last played', 'Today, 9:42 pm'),
      TrackInfoEntry('Added', '2 March 2025'),
    ]);
  });

  group('Format', () {
    test('lossless: bit depth and sample rate', () {
      expect(trackInfoFormat(artboardTrack(), l10n), 'FLAC, 24-bit / 96 kHz');
      expect(
        trackInfoFormat(artboardTrack(sampleRate: 44100), l10n),
        'FLAC, 24-bit / 44.1 kHz',
      );
      expect(
        trackInfoFormat(artboardTrack(bitsPerSample: null), l10n),
        'FLAC, 96 kHz',
      );
      expect(
        trackInfoFormat(artboardTrack(sampleRate: null), l10n),
        'FLAC, 24-bit',
      );
      expect(
        trackInfoFormat(
          artboardTrack(sampleRate: null, bitsPerSample: null),
          l10n,
        ),
        'FLAC',
      );
    });

    test('lossy: the sample rate only (its bitrate has its own line)', () {
      expect(
        trackInfoFormat(
          artboardTrack(
            mimeType: 'audio/mpeg',
            sampleRate: 44100,
            bitsPerSample: 16,
          ),
          l10n,
        ),
        'MP3, 44.1 kHz',
      );
      expect(
        trackInfoFormat(
          artboardTrack(mimeType: 'audio/mp4', sampleRate: 48000),
          l10n,
        ),
        'M4A, 48 kHz',
      );
    });

    test('an unnamed format goes by the file extension, or is left out', () {
      expect(
        trackInfoFormat(
          artboardTrack(
            mimeType: 'audio/x-matroska',
            fileName: 'live.mka',
            sampleRate: 48000,
          ),
          l10n,
        ),
        'MKA, 48 kHz',
      );
      expect(
        trackInfoFormat(
          artboardTrack(mimeType: null, fileName: 'no-extension'),
          l10n,
        ),
        isNull,
      );
      final data = TrackInfoViewData.of(
        artboardTrack(mimeType: null, fileName: null),
        plays: 0,
        lastPlayed: null,
        today: today,
        l10n: l10n,
      );
      expect(data.file.map((e) => e.label), isNot(contains('Format')));
    });
  });

  test('Bitrate in whole kbps with grouping; unknown is left out', () {
    expect(trackInfoBitrate(2812000, l10n), '2,812 kbps');
    expect(trackInfoBitrate(320499, l10n), '320 kbps');
    expect(trackInfoBitrate(null, l10n), isNull);
    expect(trackInfoBitrate(0, l10n), isNull);
  });

  test('Size in decimal units, one decimal under 100', () {
    expect(trackInfoSizeText(78200000, l10n), '78.2 MB');
    expect(trackInfoSizeText(28400000, l10n), '28.4 MB');
    expect(trackInfoSizeText(123456789, l10n), '123 MB');
    expect(trackInfoSizeText(1234567890, l10n), '1.2 GB');
    expect(trackInfoSizeText(820000, l10n), '820 KB');
    expect(trackInfoSizeText(1, l10n), '1 KB');
  });

  group('Location', () {
    test('the phone\'s storage is not named; a card is', () {
      expect(
        trackInfoLocation(artboardTrack(), l10n),
        'Music / Mira Solanke / Low Tide Radio / salt-in-the-wiring.flac',
      );
      expect(
        trackInfoLocation(
          artboardTrack(folderPath: '1234-ABCD/Music/Demos', fileName: 'a.mp3'),
          l10n,
        ),
        'SD card / Music / Demos / a.mp3',
      );
    });

    test('the file name alone, the folder alone, or nothing', () {
      expect(
        trackInfoLocation(artboardTrack(folderPath: null), l10n),
        'salt-in-the-wiring.flac',
      );
      expect(
        trackInfoLocation(
          artboardTrack(folderPath: 'external_primary/Music', fileName: null),
          l10n,
        ),
        'Music',
      );
      expect(
        trackInfoLocation(
          artboardTrack(folderPath: null, fileName: null),
          l10n,
        ),
        isNull,
      );
    });
  });

  test('ReplayGain: track and album gains with their sign, one decimal; '
      'left out when the file has none', () {
    expect(trackInfoReplayGain(ReplayGain.none, l10n), isNull);
    expect(
      trackInfoReplayGain(
        const ReplayGain(trackGainDb: -6.54, albumGainDb: -7.1),
        l10n,
      ),
      'Track −6.5 dB, album −7.1 dB',
    );
    expect(
      trackInfoReplayGain(const ReplayGain(trackGainDb: 1.2), l10n),
      'Track +1.2 dB',
    );
    expect(
      trackInfoReplayGain(
        const ReplayGain(albumGainDb: 0, albumPeak: 0.98),
        l10n,
      ),
      'Album +0.0 dB',
    );
    // A peak alone gives no gain: no line.
    expect(trackInfoReplayGain(const ReplayGain(trackPeak: 0.9), l10n), isNull);

    final data = TrackInfoViewData.of(
      artboardTrack(replayGain: const ReplayGain(trackGainDb: -6.54)),
      plays: 0,
      lastPlayed: null,
      today: today,
      l10n: l10n,
    );
    expect(data.file.last, const TrackInfoEntry('ReplayGain', 'Track −6.5 dB'));
  });

  group('Credits', () {
    test('album artist only when it differs from the artist', () {
      List<TrackInfoEntry> credits(String? albumArtist) => TrackInfoViewData.of(
        artboardTrack(albumArtist: albumArtist),
        plays: 0,
        lastPlayed: null,
        today: today,
        l10n: l10n,
      ).credits;
      expect(credits('Mira Solanke').first.label, 'Genre');
      expect(credits('').first.label, 'Genre');
      expect(
        credits('Various Artists').first,
        const TrackInfoEntry('Album artist', 'Various Artists'),
      );
    });

    test('track number with the disc from disc 2 on', () {
      expect(trackInfoTrackNumber(artboardTrack(), l10n), '3');
      expect(trackInfoTrackNumber(artboardTrack(discNumber: 1), l10n), '3');
      expect(
        trackInfoTrackNumber(artboardTrack(discNumber: 2), l10n),
        'Disc 2, track 3',
      );
      expect(
        trackInfoTrackNumber(artboardTrack(trackNumber: null), l10n),
        null,
      );
    });

    test('a song whose tags give none of them has no credits', () {
      final data = TrackInfoViewData.of(
        artboardTrack(genre: null, trackNumber: null, year: null),
        plays: 0,
        lastPlayed: null,
        today: today,
        l10n: l10n,
      );
      expect(data.credits, isEmpty);
    });
  });

  test('Your listening: plays with grouping, last played as History heads '
      'its day, no last played before the first play', () {
    TrackInfoViewData at(DateTime? lastPlayed, {int plays = 3}) =>
        TrackInfoViewData.of(
          artboardTrack(),
          plays: plays,
          lastPlayed: lastPlayed,
          today: today,
          l10n: l10n,
        );
    expect(
      at(DateTime(2026, 12, 1, 8, 5)).listening[1].value,
      'Yesterday, 8:05 am',
    );
    expect(
      at(DateTime(2026, 11, 12, 19, 30)).listening[1].value,
      '12 November, 7:30 pm',
    );
    expect(
      at(DateTime(2025, 6, 1, 12)).listening[1].value,
      '1 June 2025, 12:00 pm',
    );
    expect(at(null, plays: 0).listening, const [
      TrackInfoEntry('Plays', '0'),
      TrackInfoEntry('Added', '2 March 2025'),
    ]);
    expect(at(null, plays: 1204).listening.first.value, '1,204');
  });
}
