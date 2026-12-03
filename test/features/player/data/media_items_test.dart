import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';

import '../../library/domain/fixtures.dart';

void main() {
  group('fromTrack', () {
    final album = File('/data/user/0/app/files/artwork/large/ms_31');

    test('carries what the notification and lock screen show', () {
      final track = sampleTrack();
      final item = OffbeatMediaItems.fromTrack(track, albumArtwork: album);

      expect(item.id, 'ms:101');
      expect(item.title, 'Salt in the Wiring');
      expect(item.artist, 'Mira Solanke');
      expect(item.album, 'Low Tide Radio');
      expect(item.genre, 'Indie');
      expect(item.duration, const Duration(minutes: 3, seconds: 42));
      expect(item.artUri, Uri.file(album.path));
      expect(
        OffbeatMediaItems.sourceOf(item),
        Uri.parse('content://media/external/audio/media/101'),
      );
    });

    test('BUG-010: a blank artist reads the given "Unknown artist"; '
        'a tagged one is kept', () {
      final blank = sampleTrack().copyWith(artist: '');
      expect(
        OffbeatMediaItems.fromTrack(
          blank,
          unknownArtist: 'Unknown artist',
        ).artist,
        'Unknown artist',
      );
      expect(
        OffbeatMediaItems.fromTrack(
          sampleTrack(),
          unknownArtist: 'Unknown artist',
        ).artist,
        'Mira Solanke',
      );
    });

    test('artwork from the tag editor wins over the album thumbnail', () {
      final track = sampleTrack().copyWith(
        artworkPath: '/data/user/0/app/files/covers/mine.jpg',
      );
      final item = OffbeatMediaItems.fromTrack(track, albumArtwork: album);
      expect(item.artUri, Uri.file('/data/user/0/app/files/covers/mine.jpg'));
    });

    test('an empty tag-editor path falls back to the album thumbnail', () {
      final track = sampleTrack().copyWith(artworkPath: '');
      final item = OffbeatMediaItems.fromTrack(track, albumArtwork: album);
      expect(item.artUri, Uri.file(album.path));
    });

    test('no artwork at all: no art URI; artwork is always a local file', () {
      expect(OffbeatMediaItems.fromTrack(sampleTrack()).artUri, isNull);
      final item = OffbeatMediaItems.fromTrack(
        sampleTrack(),
        albumArtwork: album,
      );
      expect(item.artUri!.scheme, 'file');
    });
  });

  group('artworkOf (WI-025: the accent is cached per album)', () {
    final album = File('/data/user/0/app/files/artwork/large/ms_31');

    test('album artwork: the album id, the same for every track of it', () {
      final first = OffbeatMediaItems.fromTrack(
        sampleTrack(),
        albumArtwork: album,
      );
      final second = OffbeatMediaItems.fromTrack(
        sampleTrack().copyWith(id: MediaId.mediaStore(102), title: 'Other'),
        albumArtwork: album,
      );
      final artwork = OffbeatMediaItems.artworkOf(first)!;
      expect(artwork.id, sampleTrack().albumId.value);
      expect(artwork.uri, Uri.file(album.path));
      expect(OffbeatMediaItems.artworkOf(second), artwork);
    });

    test("a track's own picture is its own artwork", () {
      final item = OffbeatMediaItems.fromTrack(
        sampleTrack().copyWith(
          artworkPath: '/data/user/0/app/files/covers/mine.jpg',
        ),
        albumArtwork: album,
      );
      final artwork = OffbeatMediaItems.artworkOf(item)!;
      expect(artwork.id, 'file:/data/user/0/app/files/covers/mine.jpg');
      expect(artwork.id, isNot(sampleTrack().albumId.value));
    });

    test('no artwork, or no item: null', () {
      expect(OffbeatMediaItems.artworkOf(null), isNull);
      final bare = OffbeatMediaItems.fromTrack(sampleTrack());
      expect(OffbeatMediaItems.artworkOf(bare), isNull);
      expect(bare.extras!.containsKey(OffbeatMediaItems.artworkIdKey), isFalse);
    });

    test('an item built elsewhere is keyed by its artwork URI', () {
      final item = MediaItem(
        id: 'ms:9',
        title: 'Song',
        artUri: Uri.file('/covers/9.jpg'),
      );
      expect(OffbeatMediaItems.artworkOf(item), (
        id: 'file:///covers/9.jpg',
        uri: Uri.file('/covers/9.jpg'),
      ));
    });
  });

  group('replayGainOf (WI-042)', () {
    test('a track\'s ReplayGain travels in the extras', () {
      const gain = ReplayGain(
        trackGainDb: -6.5,
        trackPeak: 0.95,
        albumGainDb: -7.25,
        albumPeak: 0.99,
      );
      final item = OffbeatMediaItems.fromTrack(
        sampleTrack().copyWith(replayGain: gain),
      );
      expect(OffbeatMediaItems.replayGainOf(item), gain);
    });

    test('only the values the track has', () {
      final item = OffbeatMediaItems.fromTrack(
        sampleTrack().copyWith(replayGain: const ReplayGain(trackGainDb: 2)),
      );
      expect(
        item.extras!.keys,
        isNot(contains(OffbeatMediaItems.albumGainKey)),
      );
      expect(
        OffbeatMediaItems.replayGainOf(item),
        const ReplayGain(trackGainDb: 2),
      );
    });

    test('none for an untagged track, no item or an item built elsewhere', () {
      expect(
        OffbeatMediaItems.replayGainOf(
          OffbeatMediaItems.fromTrack(sampleTrack()),
        ),
        same(ReplayGain.none),
      );
      expect(OffbeatMediaItems.replayGainOf(null), same(ReplayGain.none));
      expect(
        OffbeatMediaItems.replayGainOf(
          const MediaItem(id: 'x', title: 'x', extras: {'rgTrackGain': 'loud'}),
        ),
        same(ReplayGain.none),
      );
    });
  });

  test('sourceOf reads the URI from the extras', () {
    const item = MediaItem(
      id: 'ms:12',
      title: 'Song',
      extras: {OffbeatMediaItems.uriKey: 'content://media/external/audio/12'},
    );
    expect(
      OffbeatMediaItems.sourceOf(item),
      Uri.parse('content://media/external/audio/12'),
    );
  });

  test('sourceOf refuses an item without a usable URI', () {
    for (final extras in <Map<String, dynamic>?>[
      null,
      {},
      {OffbeatMediaItems.uriKey: ''},
      {OffbeatMediaItems.uriKey: 12},
    ]) {
      final item = MediaItem(id: 'ms:1', title: 'Song', extras: extras);
      expect(
        () => OffbeatMediaItems.sourceOf(item),
        throwsArgumentError,
        reason: 'extras: $extras',
      );
    }
  });

  group('albumPlaceOf (WI-043: consecutive album tracks)', () {
    test('album id, disc and track number from the track', () {
      final track = sampleTrack().copyWith(trackNumber: 4, discNumber: 2);
      final item = OffbeatMediaItems.fromTrack(track);
      expect(OffbeatMediaItems.albumPlaceOf(item), (
        album: track.albumId.value,
        disc: 2,
        track: 4,
      ));
    });

    test('null without a track number or for an item built elsewhere', () {
      final item = OffbeatMediaItems.fromTrack(sampleTrack());
      final untagged = item.copyWith(
        extras: {...item.extras!}..remove(OffbeatMediaItems.trackNumberKey),
      );
      expect(OffbeatMediaItems.albumPlaceOf(item), isNotNull);
      expect(OffbeatMediaItems.albumPlaceOf(untagged), isNull);
      expect(
        OffbeatMediaItems.albumPlaceOf(const MediaItem(id: 'x', title: 'x')),
        isNull,
      );
      expect(OffbeatMediaItems.albumPlaceOf(null), isNull);
    });
  });
}
