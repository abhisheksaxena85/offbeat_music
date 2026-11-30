// Album, Artist, Genre and Folder.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/folder.dart';
import 'package:offbeat_music/features/library/domain/genre.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import '../../value_equality.dart';

void main() {
  group('Album', () {
    Album album({
      int id = 31,
      String title = 'Low Tide Radio',
      String artist = 'Mira Solanke',
      int artistId = 7,
      int? year = 2025,
      int trackCount = 10,
    }) => Album(
      id: MediaId.mediaStore(id),
      title: title,
      artist: artist,
      artistId: MediaId.mediaStore(artistId),
      year: year,
      trackCount: trackCount,
    );

    test('value equality covers every field', () {
      expectValueEquality(album(), album(), {
        'id': album(id: 32),
        'title': album(title: 'Windowseat'),
        'artist': album(artist: 'Okonkwo Bell'),
        'artistId': album(artistId: 8),
        'year': album(year: null),
        'trackCount': album(trackCount: 11),
      });
    });
  });

  group('Artist', () {
    Artist artist({
      int id = 7,
      String name = 'Mira Solanke',
      int albumCount = 2,
      int trackCount = 18,
    }) => Artist(
      id: MediaId.mediaStore(id),
      name: name,
      albumCount: albumCount,
      trackCount: trackCount,
    );

    test('value equality covers every field', () {
      expectValueEquality(artist(), artist(), {
        'id': artist(id: 8),
        'name': artist(name: 'Okonkwo Bell'),
        'albumCount': artist(albumCount: 3),
        'trackCount': artist(trackCount: 19),
      });
    });
  });

  // Calls through tear-offs are never const, so each call builds a new
  // instance (const instances with equal arguments are one object).
  group('Genre', () {
    test('value equality covers every field', () {
      const genre = Genre.new;
      expectValueEquality(
        genre(name: 'Indie', trackCount: 4),
        genre(name: 'Indie', trackCount: 4),
        {
          'name': genre(name: 'Folk', trackCount: 4),
          'trackCount': genre(name: 'Indie', trackCount: 5),
        },
      );
    });
  });

  group('Folder', () {
    test('value equality covers every field', () {
      const folder = Folder.new;
      expectValueEquality(
        folder(path: 'Music/Mira Solanke', trackCount: 3),
        folder(path: 'Music/Mira Solanke', trackCount: 3),
        {
          'path': folder(path: 'Music', trackCount: 3),
          'trackCount': folder(path: 'Music/Mira Solanke', trackCount: 4),
        },
      );
    });

    test('normalizePath turns MediaStore RELATIVE_PATH into the key', () {
      expect(
        Folder.normalizePath('Music/Mira Solanke/Low Tide Radio/'),
        'Music/Mira Solanke/Low Tide Radio',
      );
      expect(Folder.normalizePath('/Music//Live/'), 'Music/Live');
      expect(Folder.normalizePath(r'Music\Live'), 'Music/Live');
      expect(Folder.normalizePath('Download'), 'Download');
      expect(() => Folder.normalizePath('/'), throwsArgumentError);
      expect(() => Folder.normalizePath(''), throwsArgumentError);
    });

    test('name and parentPath', () {
      const nested = Folder(
        path: 'Music/Mira Solanke/Low Tide Radio',
        trackCount: 10,
      );
      expect(nested.name, 'Low Tide Radio');
      expect(nested.parentPath, 'Music/Mira Solanke');
      const top = Folder(path: 'Music', trackCount: 1);
      expect(top.name, 'Music');
      expect(top.parentPath, isNull);
    });
  });
}
