// WI-034 session 2: Studio's quality badge on the Album (`B-S20-Album`,
// "FLAC 24-bit"): format from the MIME type, bit depth (lossless) or
// bitrate (lossy) when every file agrees.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_quality.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_album_view.dart';

import '../../data/seeded_library.dart';

/// Track n of album 0 with only the file details the badge reads.
Track _file(int n, String? mime, {int? bits, int? bitrate}) {
  final seed = seedTrack(0, n);
  return Track(
    id: seed.id,
    uri: seed.uri,
    title: seed.title,
    artist: seed.artist,
    artistId: seed.artistId,
    album: seed.album,
    albumId: seed.albumId,
    duration: seed.duration,
    dateAdded: seed.dateAdded,
    dateModified: seed.dateModified,
    mimeType: mime,
    bitsPerSample: bits,
    bitrate: bitrate,
  );
}

void main() {
  final l10n = AppLocalizationsEn();

  test('FLAC files of one bit depth: "FLAC 24-bit"', () {
    final quality = AudioQuality.of([
      for (var n = 0; n < 3; n++) _file(n, 'audio/flac', bits: 24),
    ]);
    expect(quality, const AudioQuality(AudioFormat.flac, bitDepth: 24));
    expect(qualityText(quality!, l10n), 'FLAC 24-bit');
  });

  test('MP3 files of one bitrate: "MP3 320 kbps" (rounded to kbps)', () {
    final quality = AudioQuality.of([
      _file(0, 'audio/mpeg', bitrate: 320000),
      _file(1, 'audio/mpeg', bitrate: 319800),
    ]);
    expect(quality, const AudioQuality(AudioFormat.mp3, kbps: 320));
    expect(qualityText(quality!, l10n), 'MP3 320 kbps');
  });

  test('files that differ in bit depth or bitrate, or have none: the '
      'format alone', () {
    expect(
      AudioQuality.of([
        _file(0, 'audio/flac', bits: 16),
        _file(1, 'audio/flac', bits: 24),
      ]),
      const AudioQuality(AudioFormat.flac),
    );
    final vbr = AudioQuality.of([
      _file(0, 'audio/mpeg', bitrate: 245000),
      _file(1, 'audio/mpeg', bitrate: 251000),
    ]);
    expect(vbr, const AudioQuality(AudioFormat.mp3));
    expect(qualityText(vbr!, l10n), 'MP3');
    expect(
      AudioQuality.of([_file(0, 'audio/flac')]),
      const AudioQuality(AudioFormat.flac),
    );
    // A lossy format never shows a bit depth, a lossless one no bitrate.
    expect(
      AudioQuality.of([_file(0, 'audio/mpeg', bits: 16)]),
      const AudioQuality(AudioFormat.mp3),
    );
  });

  test('no badge: no tracks, an unknown format, or mixed formats', () {
    expect(AudioQuality.of(const []), isNull);
    expect(AudioQuality.of([_file(0, null)]), isNull);
    expect(AudioQuality.of([_file(0, 'audio/x-unknown')]), isNull);
    expect(
      AudioQuality.of([_file(0, 'audio/flac'), _file(1, 'audio/mpeg')]),
      isNull,
    );
  });

  test('MIME types as MediaStore reports them', () {
    expect(AudioFormat.ofMimeType('audio/x-flac'), AudioFormat.flac);
    expect(AudioFormat.ofMimeType('AUDIO/FLAC'), AudioFormat.flac);
    expect(AudioFormat.ofMimeType('audio/mp4'), AudioFormat.m4a);
    expect(AudioFormat.ofMimeType('audio/x-wav'), AudioFormat.wav);
    expect(AudioFormat.ofMimeType('audio/ogg'), AudioFormat.ogg);
    expect(AudioFormat.ofMimeType('audio/opus'), AudioFormat.opus);
    expect(AudioFormat.wav.lossless, isTrue);
    expect(AudioFormat.aac.lossless, isFalse);
  });
}
