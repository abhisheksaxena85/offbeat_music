// Ranked search on the seeded library (WI-023, AC2): top result, grouped
// results, and lyric matches with the line that matched.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/search/domain/library_search.dart';
import 'package:offbeat_music/features/search/domain/search_results.dart';
import 'package:offbeat_music/features/search/domain/search_text.dart';

import '../../library/data/seeded_library.dart';
import '../search_samples.dart';

void main() {
  late AppDatabase db;
  late LibrarySearch search;

  setUp(() async {
    db = await openSeededLibrary();
    await addSearchSamples(db);
    search = LibrarySearch(DriftSearchIndex(db));
  });

  tearDown(() => db.close());

  List<MediaId> ids(List<Track> tracks) => [for (final t in tracks) t.id];

  String highlighted(LyricLine line) =>
      [for (final h in line.highlights) line.text.substring(h.start, h.end)]
          .join('|');

  group('"low tide", as on the Results artboard', () {
    late SearchResults results;
    setUp(() async => results = await search.search('low tide'));

    test('top result: the album, over its title track', () {
      final top = results.top;
      expect(top, isA<AlbumHit>());
      expect((top! as AlbumHit).album.id, seedAlbumId(0));
      expect(top.tier, MatchTier.prefix);
      // The top result is not repeated in its group.
      expect(results.albums, isEmpty);
    });

    test('songs: the title track first, then by plays, then A–Z', () {
      expect(results.songs, hasLength(10));
      expect(ids(results.songs.take(3).toList()), [
        seedTrackId(0, 2),
        seedTrackId(0, 0),
        seedTrackId(0, 1),
      ]);
      expect(results.songs.first.title, titleTrack);
    });

    test('in the lyrics: the matching line, phrase lines first', () {
      expect(
        [for (final m in results.lyrics) m.track.id],
        [seedTrackId(5, 3), seedTrackId(7, 1)],
      );
      final phrase = results.lyrics.first.line;
      expect(phrase.text, 'Low tide radio, play it slow');
      expect(highlighted(phrase), 'Low tide');
      final apart = results.lyrics.last.line;
      expect(apart.text, 'the tide is low tonight');
      expect(highlighted(apart), 'tide|low');
    });

    test('lyrics with the words on different lines are left out, and a '
        'song already found by its album is not repeated', () {
      final lyricIds = [for (final m in results.lyrics) m.track.id];
      expect(lyricIds, isNot(contains(seedTrackId(8, 8))));
      expect(lyricIds, isNot(contains(seedTrackId(0, 5))));
      expect(results.isEmpty, isFalse);
    });
  });

  group('top result rule', () {
    test(
      'an exact song beats an album that only starts with the words',
      () async {
        final results = await search.search('glass');

        expect(results.top, isA<SongHit>());
        expect((results.top! as SongHit).track.title, exactSong);
        expect(results.top!.tier, MatchTier.exact);
        expect([for (final a in results.albums) a.title], ['Glass Elevator']);
        expect(ids(results.songs), isNot(contains(seedTrackId(3, 0))));
      },
    );

    test('an artist name wins and leaves the artists group', () async {
      final results = await search.search('mira');

      expect((results.top! as ArtistHit).artist.name, 'Mira Solanke');
      expect(results.artists, isEmpty);
      // Mira's songs are found by their artist.
      expect(results.songs, hasLength(30));
    });

    test('on an equal tier: artist, album, playlist, song', () async {
      // "Paper": two albums start with it; nothing else does.
      final paper = await search.search('paper');
      expect((paper.top! as AlbumHit).album.title, 'Paper Lanterns');
      expect([for (final a in paper.albums) a.title], ['Paper Moons']);

      // "late": the playlist "Late shift" only.
      final late = await search.search('late');
      expect((late.top! as PlaylistHit).playlist.playlist.name, 'Late shift');
      expect(late.playlists, isEmpty);
    });

    test('a lyrics-only search has no top result', () async {
      final results = await search.search('wiring');

      expect(results.top, isNull);
      expect(results.songs, isEmpty);
      expect(
        [for (final m in results.lyrics) m.line.text],
        ['Salt in the wiring'],
      );
    });

    test('songs found only by album or artist make no top result', () async {
      final results = await search.search('solanke slack');

      expect(results.top, isNull);
      expect(results.songs, hasLength(10));
    });
  });

  group('grouping', () {
    test('albums, artists and playlists by tier, then A–Z', () async {
      // "ha": artist Halden Reyes, album Harbour Sessions; "Harbour" also
      // starts several song titles.
      final results = await search.search('ha');

      expect(results.top, isA<ArtistHit>());
      expect([for (final a in results.albums) a.title], ['Harbour Sessions']);
      // Songs titled "Harbour …" first; then songs found by their artist
      // or album (Halden Reyes, Harbour Sessions).
      final titled = [
        for (final t in results.songs) sortKeyOfTitle(t).startsWith('harbour'),
      ];
      expect(titled.first, isTrue);
      expect(titled.indexOf(false), titled.lastIndexOf(true) + 1);
      expect(titled, contains(false));
    });

    test('case, accents and punctuation do not matter', () async {
      final ecume = await search.search('ÉCUME!');
      expect((ecume.top! as AlbumHit).album.title, 'Écume');
      expect(ecume.top!.tier, MatchTier.exact);

      final elan = await search.search('elan');
      expect((elan.top! as ArtistHit).artist.name, 'Élan Vital');
    });

    test('limits keep the best of each group', () async {
      final limited = LibrarySearch(
        DriftSearchIndex(db),
        limits: const SearchLimits(songs: 3, lyrics: 1),
      );
      final results = await limited.search('low tide');

      expect(ids(results.songs), [
        seedTrackId(0, 2),
        seedTrackId(0, 0),
        seedTrackId(0, 1),
      ]);
      expect([for (final m in results.lyrics) m.track.id], [seedTrackId(5, 3)]);
    });

    test(
      'when the top result is a song, the group still holds its limit',
      () async {
        final limited = LibrarySearch(
          DriftSearchIndex(db),
          limits: const SearchLimits(songs: 2),
        );
        final results = await limited.search('copper no');

        expect(results.top, isA<SongHit>());
        expect(results.songs, hasLength(2));
        expect(
          ids(results.songs),
          isNot(contains((results.top! as SongHit).track.id)),
        );
      },
    );
  });

  group('nothing to find', () {
    test('blank or punctuation-only text', () async {
      for (final text in ['', '   ', '!?']) {
        final results = await search.search(text);
        expect(results.isEmpty, isTrue, reason: '"$text"');
        expect(results.query, text);
      }
    });

    test('unknown words, time tags and search syntax', () async {
      for (final text in ['zzzz', '42', 'low AND', '"*"', 'NEAR(low']) {
        final results = await search.search(text);
        expect(results.lyrics, isEmpty, reason: text);
        if (text == 'zzzz') expect(results.isEmpty, isTrue);
      }
    });
  });
}

String sortKeyOfTitle(Track track) => SearchQuery(track.title).keys.join(' ');
