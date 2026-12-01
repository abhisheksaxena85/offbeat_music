// WI-055: where a play's queue was started from, and how it is stored.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

void main() {
  final sources = <PlaySource>[
    AlbumPlaySource(MediaId.mediaStore(104)),
    ArtistPlaySource(MediaId.mediaStore(12)),
    const PlaylistPlaySource(0),
    const PlaylistPlaySource(37),
    PlaySource.liked,
    PlaySource.other,
  ];

  test('each source is stored as a kind and an id, other as nothing', () {
    expect(
      [for (final s in sources) (s.storedKind, s.storedId)],
      [
        ('album', 'ms:104'),
        ('artist', 'ms:12'),
        ('playlist', '0'),
        ('playlist', '37'),
        ('liked', null),
        (null, null),
      ],
    );
  });

  test('what is stored reads back as the same source', () {
    for (final source in sources) {
      expect(PlaySource.fromStored(source.storedKind, source.storedId), source);
    }
  });

  test('null, an unknown kind or an id that does not fit reads as other', () {
    for (final (kind, id) in [
      (null, null),
      (null, 'ms:1'),
      ('radio', 'x'),
      ('album', null),
      ('album', 'not an id'),
      ('artist', 'xx:1'),
      ('playlist', null),
      ('playlist', '-1'),
      ('playlist', '007'),
      ('playlist', 'ms:3'),
      ('liked', 'ms:1'),
      ('other', null),
    ]) {
      expect(
        PlaySource.fromStored(kind, id),
        PlaySource.other,
        reason: '$kind / $id',
      );
    }
  });

  test('equality by kind and id', () {
    expect(
      AlbumPlaySource(MediaId.mediaStore(1)),
      AlbumPlaySource(MediaId.mediaStore(1)),
    );
    expect(
      AlbumPlaySource(MediaId.mediaStore(1)),
      isNot(ArtistPlaySource(MediaId.mediaStore(1))),
    );
    expect(const PlaylistPlaySource(1), isNot(const PlaylistPlaySource(2)));
    expect(
      const PlaylistPlaySource(1).hashCode,
      const PlaylistPlaySource(1).hashCode,
    );
    expect(PlaySource.liked, isNot(PlaySource.other));
  });

  test('WI-035: a daily mix is a playlist stored as mix:<mix id>, read '
      'back as the mix', () {
    const mix = DailyMixPlaySource('genre:jazz');
    expect(mix.kind, PlaySourceKind.playlist);
    expect((mix.storedKind, mix.storedId), ('playlist', 'mix:genre:jazz'));
    expect(PlaySource.fromStored('playlist', 'mix:genre:jazz'), mix);
    expect(
      PlaySource.fromStored('playlist', 'mix:library:2'),
      const DailyMixPlaySource('library:2'),
    );
    expect(PlaySource.fromStored('playlist', 'mix:'), PlaySource.other);
    expect(mix, isNot(const DailyMixPlaySource('genre:folk')));
    expect(mix, isNot(const PlaylistPlaySource(1)));
  });
}
