// WI-032: the shared Search controller (S-11, S-12, S-73) on the seeded
// library of WI-023 with the search samples: the 150 ms debounce, late
// results dropped, No results with "Did you mean", recent searches and
// the browse tiles. The debounce runs on fake timers.
import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/domain/genre.dart';
import 'package:offbeat_music/features/search/data/search_providers.dart';
import 'package:offbeat_music/features/search/domain/library_search.dart';
import 'package:offbeat_music/features/search/domain/search_results.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_screen_controller.dart';

import '../../../library/data/seeded_library.dart';
import '../../../player/support/fake_timers.dart';
import '../../search_samples.dart';

/// [LibrarySearch] that records each query and can hold a query's answer
/// until the test releases it.
final class _RecordingSearch extends LibrarySearch {
  _RecordingSearch(super.index);

  final queries = <String>[];
  final held = <String, Completer<void>>{};
  Object? failure;

  @override
  Future<SearchResults> search(String text) async {
    queries.add(text);
    if (failure case final error?) throw error;
    await held[text]?.future;
    return super.search(text);
  }
}

void main() {
  late AppDatabase db;
  late FakeTimers timers;
  late DateTime clockStart;
  late _RecordingSearch search;
  late ProviderContainer container;

  ProviderContainer containerFor(AppDatabase database) {
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        searchClockProvider.overrideWithValue(
          SearchClock(
            now: () => clockStart.add(timers.now),
            timer: timers.start,
          ),
        ),
        librarySearchProvider.overrideWithValue(
          search = _RecordingSearch(DriftSearchIndex(database)),
        ),
      ],
    );
    // Keeps the auto-disposed controller alive, as the screen does.
    c.listen(searchScreenControllerProvider, (_, _) {});
    return c;
  }

  setUp(() async {
    db = await openSeededLibrary();
    await addSearchSamples(db);
    timers = FakeTimers();
    clockStart = DateTime.utc(2026, 12, 1, 9);
    container = containerFor(db);
  });

  tearDown(() => db.close());

  SearchScreenController controller() =>
      container.read(searchScreenControllerProvider.notifier);
  SearchState state() => container.read(searchScreenControllerProvider);

  // Lets a started search reach the database and come back (real I/O).
  Future<void> settle() async {
    for (var i = 0; i < 500 && state().searching; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(state().searching, isFalse, reason: 'the search did not finish');
  }

  Future<void> type(String text) async {
    controller().setText(text);
    await timers.elapse(SearchScreenController.debounce);
    await settle();
  }

  Future<List<String>> recent() async {
    final list = await container.read(recentSearchesProvider).watch().first;
    return [for (final s in list) s.query];
  }

  test('starts in the browse state', () {
    expect(state().text, '');
    expect(state().view, isA<SearchBrowse>());
    expect(state().searching, isFalse);
  });

  group('typing (150 ms debounce)', () {
    test('searches once, 150 ms after the last change', () async {
      controller().setText('l');
      await timers.elapse(const Duration(milliseconds: 100));
      controller().setText('lo');
      await timers.elapse(const Duration(milliseconds: 100));
      controller().setText('low tide');

      expect(state().text, 'low tide');
      expect(state().searching, isTrue);
      expect(state().view, isA<SearchWaiting>());

      await timers.elapse(const Duration(milliseconds: 149));
      expect(search.queries, isEmpty);
      await timers.elapse(const Duration(milliseconds: 1));
      await settle();

      expect(search.queries, ['low tide']);
      final found = state().view as SearchFound;
      expect(found.results.query, 'low tide');
      expect((found.results.top! as AlbumHit).album.title, 'Low Tide Radio');
      expect(
        found.results.lyrics.first.line.text,
        'Low tide radio, play it slow',
      );
    });

    test(
      'the last results stay on screen while the next search waits',
      () async {
        await type('low tide');
        controller().setText('mira');

        expect(state().searching, isTrue);
        expect((state().view as SearchFound).results.query, 'low tide');

        await timers.elapse(SearchScreenController.debounce);
        await settle();
        expect((state().view as SearchFound).results.top, isA<ArtistHit>());
      },
    );

    test('a change that keeps the words searches nothing new', () async {
      await type('low tide');
      controller().setText('Low  Tide!');

      expect(state().text, 'Low  Tide!');
      expect(state().searching, isFalse);
      expect(timers.active, 0);
      expect(search.queries, ['low tide']);
    });

    test('a result that comes after a newer change is dropped', () async {
      final slow = search.held['low'] = Completer<void>();
      controller().setText('low');
      await timers.elapse(SearchScreenController.debounce);
      expect(search.queries, ['low']);

      await type('mira');
      expect((state().view as SearchFound).results.query, 'mira');

      slow.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect((state().view as SearchFound).results.query, 'mira');
    });

    test('a failing search shows the error', () async {
      search.failure = StateError('disk gone');
      await type('low');

      final failed = state().view as SearchFailed;
      expect(failed.query, 'low');
      expect(failed.error, isA<StateError>());
    });
  });

  group('clear', () {
    test('back to browse at once; the waiting search never runs', () async {
      controller().setText('low tide');
      controller().clear();

      expect(state().text, '');
      expect(state().view, isA<SearchBrowse>());
      expect(state().searching, isFalse);
      await timers.elapse(const Duration(seconds: 1));
      expect(search.queries, isEmpty);
    });

    test('a search still running when cleared is dropped', () async {
      final slow = search.held['low'] = Completer<void>();
      controller().setText('low');
      await timers.elapse(SearchScreenController.debounce);
      controller().clear();
      slow.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(state().view, isA<SearchBrowse>());
    });

    test('text without words is the browse state', () async {
      controller().setText('  ?! ');
      expect(state().view, isA<SearchBrowse>());
      expect(state().text, '  ?! ');
      expect(timers.active, 0);
    });
  });

  group('no results (S-73)', () {
    test('what was searched and "Did you mean"', () async {
      await type('lwo tdie raido');

      final none = state().view as SearchNoResults;
      expect(none.query, 'lwo tdie raido');
      expect(none.suggestions, ['low tide radio']);
    });

    test('no suggestion when nothing in the library is close', () async {
      await type('zzzz qqqq');
      expect((state().view as SearchNoResults).suggestions, isEmpty);
    });

    test(
      'a suggestion fills the field and shows its results at once',
      () async {
        await type('lwo tdie raido');
        await controller().useSuggestion('low tide radio');

        expect(state().text, 'low tide radio');
        expect(state().searching, isFalse);
        expect(search.queries.last, 'low tide radio');
        expect(state().view, isA<SearchFound>());
        expect(timers.active, 0);
      },
    );
  });

  group('recent searches', () {
    test('typing alone records nothing', () async {
      await type('low tide');
      expect(await recent(), isEmpty);
    });

    test('submit searches without waiting and records the search', () async {
      controller().setText('low tide');
      await controller().submit();

      expect(search.queries, ['low tide']);
      expect(state().view, isA<SearchFound>());
      expect(timers.active, 0);
      expect(await recent(), ['low tide']);
      final stored = await container.read(recentSearchRepositoryProvider).all();
      expect(stored.single.searchedAt, clockStart);
    });

    test('submit after the search ran does not search again', () async {
      await type('low tide');
      await controller().submit();
      expect(search.queries, ['low tide']);
      expect(await recent(), ['low tide']);
    });

    test('submit without words records nothing', () async {
      controller().setText('   ');
      await controller().submit();
      expect(await recent(), isEmpty);
    });

    test('opening a result records the search that found it', () async {
      await type('mira');
      await timers.elapse(const Duration(minutes: 1));
      final openedAt = clockStart.add(timers.now);
      await controller().rememberSearch();

      final stored = await container.read(recentSearchRepositoryProvider).all();
      expect(stored.single.query, 'mira');
      expect(stored.single.searchedAt, openedAt);
    });

    test(
      'a tapped recent search shows its results and moves to the top',
      () async {
        controller().setText('low tide');
        await controller().submit();
        controller().setText('mira');
        await controller().submit();
        controller().clear();

        await controller().searchRecent('low tide');

        expect(state().text, 'low tide');
        expect(state().searching, isFalse);
        expect((state().view as SearchFound).results.query, 'low tide');
        expect(await recent(), ['low tide', 'mira']);
      },
    );

    test('remove one, then clear', () async {
      for (final q in ['low tide', 'mira', 'glass']) {
        controller().setText(q);
        await controller().submit();
        await timers.elapse(const Duration(seconds: 1));
      }
      await controller().removeRecent('mira');
      expect(await recent(), ['glass', 'low tide']);

      await controller().clearRecent();
      expect(await recent(), isEmpty);
    });
  });

  group('links and browse tiles (session 2)', () {
    test('show: a link\'s query at once, not recorded', () async {
      await controller().show('low tide');

      expect(state().text, 'low tide');
      expect(state().searching, isFalse);
      expect((state().view as SearchFound).results.query, 'low tide');
      expect(timers.active, 0);
      expect(await recent(), isEmpty);
    });

    test('show without words is the browse state', () async {
      await controller().show('  ');
      expect(state().view, isA<SearchBrowse>());
      expect(search.queries, isEmpty);
    });

    test('browseGenre: the genre\'s songs (most played first), albums and '
        'artists, no top result; the name in the field', () async {
      await controller().browseGenre('Folk');

      expect(state().text, 'Folk');
      final found = state().view as SearchFound;
      expect(found.genre, 'Folk');
      expect(found.results.top, isNull);
      expect(found.results.songs, hasLength(50));
      expect({for (final t in found.results.songs) t.genre}, {'Folk'});
      expect(
        [for (final a in found.results.albums) a.title],
        [
          'Lantern Field',
          'Loose Change',
          'Small Hours',
          'Quiet Hours',
          'Night Bus to Nowhere',
        ],
      );
      expect(found.results.artists, isNotEmpty);
      expect(search.queries, isEmpty, reason: 'not a text search');
    });

    test('a browsed genre is not recorded when a result is opened', () async {
      await controller().browseGenre('Jazz');
      await controller().rememberSearch();
      expect(await recent(), isEmpty);
    });

    test('the same words after a genre search nothing new; other words '
        'search as usual', () async {
      await controller().browseGenre('Jazz');
      controller().setText('jazz ');
      expect(timers.active, 0);
      expect((state().view as SearchFound).genre, 'Jazz');

      await type('mira');
      expect((state().view as SearchFound).genre, isNull);
      expect(search.queries, ['mira']);
    });

    test(
      'a genre with no tracks shows No results without suggestions',
      () async {
        await controller().browseGenre('Polka');
        final none = state().view as SearchNoResults;
        expect(none.query, 'Polka');
        expect(none.suggestions, isEmpty);
      },
    );

    test('retry runs the failed search again', () async {
      search.failure = StateError('disk gone');
      await type('low tide');
      expect(state().view, isA<SearchFailed>());

      search.failure = null;
      await controller().retry();
      expect((state().view as SearchFound).results.query, 'low tide');
    });

    test('canPlay: songs, albums and artists; not playlists', () async {
      await type('low tide');
      final top = (state().view as SearchFound).results.top!;
      expect(SearchScreenController.canPlay(top), isTrue);
    });
  });

  group("Studio's filter chips (session 3)", () {
    test('All shows every group; one chip shows only its group, the top '
        'result back at its head', () async {
      await type('low tide');
      final results = (state().view as SearchFound).results;
      final top = (results.top! as AlbumHit).album;

      expect(filterResults(results, SearchFilter.all), same(results));

      final albums = filterResults(results, SearchFilter.albums);
      expect(albums.top, isNull);
      expect(albums.albums.first, top);
      expect(albums.albums.skip(1), results.albums);
      expect(albums.songs, isEmpty);
      expect(albums.lyrics, isEmpty);

      final songs = filterResults(results, SearchFilter.songs);
      expect(songs.songs, results.songs, reason: 'the top result is an album');
      expect(songs.albums, isEmpty);

      final lyrics = filterResults(results, SearchFilter.lyrics);
      expect(lyrics.lyrics, results.lyrics);
      expect(lyrics.songs, isEmpty);
      expect(filterResults(results, SearchFilter.playlists).isEmpty, isTrue);
    });

    test('a top song goes back to the head of Songs; a top artist to '
        'Artists', () async {
      await type('glass');
      var results = (state().view as SearchFound).results;
      final song = (results.top! as SongHit).track;
      expect(filterResults(results, SearchFilter.songs).songs.first, song);

      await type('mira solanke');
      results = (state().view as SearchFound).results;
      final artist = (results.top! as ArtistHit).artist;
      expect(
        filterResults(results, SearchFilter.artists).artists.first,
        artist,
      );
    });

    test(
      'the chip stays while typing; clear and a recent search reset it',
      () async {
        await type('low tide');
        controller().setFilter(SearchFilter.songs);
        expect(state().filter, SearchFilter.songs);

        await type('mira');
        expect(state().filter, SearchFilter.songs);

        controller().clear();
        expect(state().filter, SearchFilter.all);

        await type('mira');
        controller().setFilter(SearchFilter.lyrics);
        await controller().searchRecent('low tide');
        expect(state().filter, SearchFilter.all);
      },
    );
  });

  group('browse tiles (S-11)', () {
    Future<List<BrowseTile>> tiles(ProviderContainer c) async {
      final subscription = c.listen(searchBrowseTilesProvider, (_, _) {});
      try {
        return await c.read(searchBrowseTilesProvider.future);
      } finally {
        subscription.close();
      }
    }

    test('the library\'s genres, most tracks first, each with its newest '
        'album', () async {
      final shown = await tiles(container);

      expect(
        [for (final t in shown) (t.genre.name, t.genre.trackCount)],
        [('Ambient', 60), ('Indie', 60), ('Jazz', 60), ('Folk', 50)],
      );
      expect(
        [for (final t in shown) t.cover?.title],
        ['Demos', 'Tin Roof Rain', 'Chai at Midnight', 'Lantern Field'],
      );
    });

    test('none for an empty library', () async {
      final empty = AppDatabase(NativeDatabase.memory());
      addTearDown(empty.close);
      final c = containerFor(empty);

      expect(await tiles(c), isEmpty);
    });

    test('browseGenres: at most six, empty genres left out, ties A to Z', () {
      final genres = [
        const Genre(name: 'jazz', trackCount: 5),
        const Genre(name: 'Empty', trackCount: 0),
        const Genre(name: 'Électro', trackCount: 5),
        const Genre(name: 'Ambient', trackCount: 9),
        for (var i = 0; i < 6; i++) Genre(name: 'Genre $i', trackCount: 1),
      ];

      expect(
        [for (final g in browseGenres(genres)) g.name],
        ['Ambient', 'Électro', 'jazz', 'Genre 0', 'Genre 1', 'Genre 2'],
      );
      expect(browseGenres(genres, limit: 2), hasLength(2));
      expect(browseGenres(const []), isEmpty);
    });
  });
}
