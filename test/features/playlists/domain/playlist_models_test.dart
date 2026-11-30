// Playlist, PlaylistEntry and Like.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/playlists/domain/like.dart';
import 'package:offbeat_music/features/playlists/domain/playlist.dart';
import 'package:offbeat_music/features/playlists/domain/playlist_entry.dart';

import '../../value_equality.dart';

void main() {
  final created = DateTime.utc(2026, 6, 1, 20);
  final updated = DateTime.utc(2026, 6, 2, 8);

  group('Playlist', () {
    Playlist playlist({
      int id = 1,
      String name = 'Rain on the window',
      String? description = 'Slow songs for grey afternoons',
      String? coverPath = '/data/covers/playlist-1.jpg',
      bool isSmart = false,
      DateTime? createdAt,
      DateTime? updatedAt,
    }) => Playlist(
      id: id,
      name: name,
      description: description,
      coverPath: coverPath,
      isSmart: isSmart,
      createdAt: createdAt ?? created,
      updatedAt: updatedAt ?? updated,
    );

    test('value equality covers every field', () {
      expectValueEquality(playlist(), playlist(), {
        'id': playlist(id: 2),
        'name': playlist(name: 'Rainy evenings'),
        'description': playlist(description: null),
        'coverPath': playlist(coverPath: null),
        'isSmart': playlist(isSmart: true),
        'createdAt': playlist(createdAt: updated),
        'updatedAt': playlist(updatedAt: created),
      });
    });

    test('a playlist is not smart unless marked', () {
      final plain = Playlist(
        id: 3,
        name: 'Windowseat',
        createdAt: created,
        updatedAt: created,
      );
      expect(plain.isSmart, isFalse);
      expect(plain.description, isNull);
      expect(plain.coverPath, isNull);
    });
  });

  group('PlaylistEntry', () {
    PlaylistEntry entry({
      int id = 10,
      int playlistId = 1,
      int trackId = 101,
      int position = 0,
      DateTime? addedAt,
    }) => PlaylistEntry(
      id: id,
      playlistId: playlistId,
      trackId: MediaId.mediaStore(trackId),
      position: position,
      addedAt: addedAt ?? created,
    );

    test('value equality covers every field', () {
      expectValueEquality(entry(), entry(), {
        'id': entry(id: 11),
        'playlistId': entry(playlistId: 2),
        'trackId': entry(trackId: 102),
        'position': entry(position: 1),
        'addedAt': entry(addedAt: updated),
      });
    });

    test('the same track twice is two entries', () {
      final first = entry(id: 10, position: 0);
      final again = entry(id: 11, position: 1);
      expect(first.trackId, again.trackId);
      expect(first, isNot(again));
    });
  });

  group('Like', () {
    test('value equality covers every field', () {
      expectValueEquality(
        Like(trackId: MediaId.mediaStore(101), likedAt: created),
        Like(trackId: MediaId.mediaStore(101), likedAt: created),
        {
          'trackId': Like(trackId: MediaId.mediaStore(102), likedAt: created),
          'likedAt': Like(trackId: MediaId.mediaStore(101), likedAt: updated),
        },
      );
    });
  });
}
