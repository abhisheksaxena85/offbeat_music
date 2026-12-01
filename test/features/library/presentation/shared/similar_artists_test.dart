// WI-034 session 3: Studio's "Fans also like" (S-22): the artists sharing
// an artist's genres, scored by the share of its songs in those genres.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/similar_artists.dart';

import '../../data/seeded_library.dart';

Artist _artist(int id, String name) => Artist(
  id: MediaId.mediaStore(id),
  name: name,
  albumCount: 1,
  trackCount: 10,
);

Track _tagged(int n, String? genre) {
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
    genre: genre,
  );
}

void main() {
  final me = _artist(1, 'Mira Solanke');
  final juno = _artist(2, 'Juno Varela');
  final brass = _artist(3, 'Brass Monsoon');
  final slow = _artist(4, 'The Slow Tuesdays');

  test('genres: most songs first, then A to Z; blank tags left out', () {
    expect(
      genresOf([
        _tagged(0, 'Jazz'),
        _tagged(1, 'Indie'),
        _tagged(2, 'Jazz'),
        _tagged(3, 'Ambient'),
        _tagged(4, null),
        _tagged(5, '  '),
      ]),
      [('Jazz', 2), ('Ambient', 1), ('Indie', 1)],
    );
  });

  test('scored by the songs in shared genres; ties keep the order first '
      'met; never the artist itself', () {
    final similar = similarArtists(
      me.id,
      [('Jazz', 6), ('Indie', 3), ('Folk', 1)],
      {
        'Jazz': [me, juno, slow],
        'Indie': [brass, me, slow],
        'Folk': [brass],
      },
    );
    // slow: 6 + 3 = 9; juno: 6; brass: 3 + 1 = 4.
    expect(similar, [slow, juno, brass]);

    final ties = similarArtists(
      me.id,
      [('Jazz', 2), ('Indie', 2)],
      {
        'Jazz': [juno],
        'Indie': [brass],
      },
    );
    expect(ties, [juno, brass]);
  });

  test('at most the limit; none without genres', () {
    final many = [for (var i = 10; i < 30; i++) _artist(i, 'Artist $i')];
    expect(
      similarArtists(me.id, [('Jazz', 1)], {'Jazz': many}),
      many.take(similarArtistLimit).toList(),
    );
    expect(similarArtists(me.id, const [], const {}), isEmpty);
  });
}
