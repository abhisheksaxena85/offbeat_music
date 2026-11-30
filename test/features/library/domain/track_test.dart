import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

import '../../value_equality.dart';
import 'fixtures.dart';

void main() {
  group('Track', () {
    test('value equality covers every field', () {
      final t = sampleTrack();
      expectValueEquality(t, sampleTrack(), {
        'id': t.copyWith(id: MediaId.mediaStore(102)),
        'uri': t.copyWith(uri: 'content://media/external/audio/media/999'),
        'title': t.copyWith(title: 'Tin Roof Rain'),
        'artist': t.copyWith(artist: 'Okonkwo Bell'),
        'artistId': t.copyWith(artistId: MediaId.mediaStore(8)),
        'album': t.copyWith(album: 'Windowseat'),
        'albumId': t.copyWith(albumId: MediaId.mediaStore(32)),
        'albumArtist': t.copyWith(albumArtist: 'Various'),
        'genre': t.copyWith(genre: 'Folk'),
        'trackNumber': t.copyWith(trackNumber: 4),
        'discNumber': t.copyWith(discNumber: 2),
        'year': t.copyWith(year: 2024),
        'duration': t.copyWith(duration: const Duration(minutes: 3)),
        'folderPath': t.copyWith(folderPath: 'Music'),
        'fileName': t.copyWith(fileName: 'other.flac'),
        'mimeType': t.copyWith(mimeType: 'audio/mpeg'),
        'sizeBytes': t.copyWith(sizeBytes: 1),
        'bitrate': t.copyWith(bitrate: 320000),
        'sampleRate': t.copyWith(sampleRate: 44100),
        'bitsPerSample': t.copyWith(bitsPerSample: 16),
        'dateAdded': t.copyWith(dateAdded: modified),
        'dateModified': t.copyWith(dateModified: added),
        'artworkPath': t.copyWith(artworkPath: '/data/cover.jpg'),
      });
    });

    test('optional fields may be absent', () {
      final bare = Track(
        id: MediaId.mediaStore(1),
        uri: 'content://media/external/audio/media/1',
        title: 'Loose Change',
        artist: 'Unknown artist',
        artistId: MediaId.mediaStore(2),
        album: 'Unknown album',
        albumId: MediaId.mediaStore(3),
        duration: const Duration(seconds: 5),
        dateAdded: added,
        dateModified: added,
      );
      expect(bare.genre, isNull);
      expect(bare.artworkPath, isNull);
      expect(bare, isNot(sampleTrack()));
    });

    test('copyWith without arguments returns an equal track', () {
      final t = sampleTrack();
      expect(t.copyWith(), t);
    });
  });
}
