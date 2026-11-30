import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
