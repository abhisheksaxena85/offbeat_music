// The search index on the seeded library (WI-023, AC2): FTS5 prefix
// matching by field, lyric candidates, and reading tracks back.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/search_index.dart';

import '../../search/search_samples.dart';
import 'seeded_library.dart';

void main() {
  late AppDatabase db;
  late DriftSearchIndex index;

  setUp(() async {
    db = await openSeededLibrary();
    await addSearchSamples(db);
    index = DriftSearchIndex(db);
  });

  tearDown(() => db.close());

  group('songs', () {
    Set<MediaId> idsOf(List<SongCandidate> songs) => {
      for (final c in songs) c.id,
    };

    test('by title: word starts in the title, edits applied', () async {
      final titled = await index.songsByTitle(['low', 'ti']);

      expect(idsOf(titled), {seedTrackId(0, 2)});
      expect(titled.single.title, titleTrack);
    });

    test('by artist or album: the rest of the matches, with plays', () async {
      final rest = await index.songsByArtistOrAlbum(['low', 'ti']);

      // The other nine tracks of "Low Tide Radio" (album field).
      expect(idsOf(rest), {
        for (var n = 0; n < 10; n++)
          if (n != 2) seedTrackId(0, n),
      });
      expect(rest.singleWhere((c) => c.id == seedTrackId(0, 0)).plays, 5);
    });

    test('words may match different fields', () async {
      final both = await index.songsByArtistOrAlbum(['mira', 'slack']);
      expect(idsOf(both), {for (var n = 0; n < 10; n++) seedTrackId(1, n)});
      expect(await index.songsByTitle(['mira', 'slack']), isEmpty);
    });

    test('ignore case and accents; lyrics are not a song match', () async {
      expect(await index.songsByArtistOrAlbum(['ECUME']), hasLength(10));
      expect(await index.songsByTitle(['wiring']), isEmpty);
      expect(await index.songsByArtistOrAlbum(['wiring']), isEmpty);
    });

    test('treat FTS5 syntax as text and never throw', () async {
      for (final words in [
        ['low', 'AND'],
        ['"', '*'],
        ['NEAR(low'],
        ['title:low'],
        ['-low'],
      ]) {
        await expectLater(index.songsByTitle(words), completes);
        await expectLater(index.songsByArtistOrAlbum(words), completes);
        await expectLater(index.lyrics(words, limit: 5), completes);
      }
      expect(await index.songsByTitle(const []), isEmpty);
      expect(await index.songsByArtistOrAlbum(const []), isEmpty);
      expect(ftsPrefixQueryFor(['a"b', '']), '"a""b"*');
      expect(ftsPrefixQueryFor(const ['']), isNull);
    });
  });

  group('lyrics', () {
    test('songs matched in their lyrics only, best rank first', () async {
      final low = await index.lyrics(['low', 'tide'], limit: 10);

      // 0/5 matches by its album, so it is a song, not a lyrics match.
      expect(low.map((c) => c.id).toSet(), {
        seedTrackId(5, 3),
        seedTrackId(7, 1),
        seedTrackId(8, 8),
      });
      final synced = low.singleWhere((c) => c.id == seedTrackId(5, 3));
      expect(synced.lyrics, sampleLyrics[(5, 3)]);
    });

    test('keep to the limit', () async {
      expect(await index.lyrics(['low', 'tide'], limit: 2), hasLength(2));
      expect(() => index.lyrics(['low'], limit: 0), throwsArgumentError);
    });
  });

  group('tracks', () {
    test('in the order asked, edits applied, missing ids left out', () async {
      final tracks = await index.tracks([
        seedTrackId(3, 0),
        MediaId.mediaStore(99999),
        seedTrackId(0, 2),
      ]);
      expect(
        [for (final t in tracks) (t.id, t.title)],
        [(seedTrackId(3, 0), exactSong), (seedTrackId(0, 2), titleTrack)],
      );
      expect(await index.tracks(const []), isEmpty);
    });
  });

  test('albums, artists and playlists are read in full', () async {
    expect(await index.albums(), hasLength(24));
    expect(await index.artists(), hasLength(8));
    final playlists = await index.playlists();
    expect(playlists, hasLength(4));
    expect(playlists.singleWhere((p) => p.playlist.isSmart).trackCount, isNull);
  });
}
