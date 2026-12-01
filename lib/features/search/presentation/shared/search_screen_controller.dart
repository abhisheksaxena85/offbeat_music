import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/domain/play_source.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/album.dart';
import '../../../library/domain/genre.dart';
import '../../../library/domain/library_sort.dart';
import '../../../library/domain/track.dart';
import '../../../player/data/queue_providers.dart';
import '../../../playlists/data/like_providers.dart';
import '../../data/search_providers.dart';
import '../../domain/search_results.dart';
import '../../domain/search_text.dart';
import 'search_suggestions.dart';

part 'search_screen_controller.g.dart';

// The shared Search controller (S-11, S-12, S-73; WI-032): Simple's Search
// and Studio's show the same browse state, results and No results from
// these providers; only their layouts differ (ADR-001). Ranking is
// `LibrarySearch`'s (WI-023); this adds what the screen does as the person
// types: the 150 ms debounce, recent searches, browse tiles and "Did you
// mean".

/// The clock and the one-shot timer Search uses; tests override
/// [searchClockProvider] to move time themselves.
final class SearchClock {
  const SearchClock({this.now = DateTime.now, this.timer = Timer.new});

  /// When a search is recorded in "Recent searches".
  final DateTime Function() now;
  final Timer Function(Duration duration, void Function() callback) timer;
}

@Riverpod(keepAlive: true)
SearchClock searchClock(Ref ref) => const SearchClock();

/// "Did you mean" suggestions from the library (S-73).
@Riverpod(keepAlive: true)
SearchSuggester searchSuggester(Ref ref) =>
    SearchSuggester(ref.watch(searchIndexProvider));

/// What the Search screen shows below the field.
sealed class SearchView {
  const SearchView();
}

/// No words typed: recent searches and browse tiles (S-11).
final class SearchBrowse extends SearchView {
  const SearchBrowse();
}

/// Words typed, no results yet: the first search after the browse state is
/// waiting for the debounce or for the library.
final class SearchWaiting extends SearchView {
  const SearchWaiting();
}

/// Results for [results.query] (S-12); for a browse tile, the songs,
/// albums and artists of [genre] (no top result; owner decision 2026-12-01).
final class SearchFound extends SearchView {
  const SearchFound(this.results, {this.genre});

  final SearchResults results;

  /// The genre whose music this is, or null for a search.
  final String? genre;
}

/// Nothing matched [query] (S-73): what was searched and "Did you mean"
/// [suggestions], best first (may be empty).
final class SearchNoResults extends SearchView {
  const SearchNoResults(this.query, this.suggestions);

  /// As typed.
  final String query;
  final List<String> suggestions;
}

/// The search for [query] failed.
final class SearchFailed extends SearchView {
  const SearchFailed(this.query, this.error);

  final String query;
  final Object error;
}

/// The Search screen's state: the field's [text] and what shows below it.
/// Studio's filter chips on Results (S-12 `B-S12-Results`): every group,
/// or one ([filterResults]).
enum SearchFilter { all, songs, albums, artists, playlists, lyrics }

/// [results] as [filter] shows them: unchanged for [SearchFilter.all];
/// otherwise only that group, with no top result, and the top result put
/// back at the head of its own group (it left the group to be the top
/// result, S-12).
SearchResults filterResults(SearchResults results, SearchFilter filter) {
  final top = results.top;
  return switch (filter) {
    SearchFilter.all => results,
    SearchFilter.songs => SearchResults(
      query: results.query,
      songs: [if (top case SongHit(:final track)) track, ...results.songs],
    ),
    SearchFilter.albums => SearchResults(
      query: results.query,
      albums: [if (top case AlbumHit(:final album)) album, ...results.albums],
    ),
    SearchFilter.artists => SearchResults(
      query: results.query,
      artists: [
        if (top case ArtistHit(:final artist)) artist,
        ...results.artists,
      ],
    ),
    SearchFilter.playlists => SearchResults(
      query: results.query,
      playlists: [
        if (top case PlaylistHit(:final playlist)) playlist,
        ...results.playlists,
      ],
    ),
    SearchFilter.lyrics => SearchResults(
      query: results.query,
      lyrics: results.lyrics,
    ),
  };
}

final class SearchState {
  const SearchState({
    this.text = '',
    this.view = const SearchBrowse(),
    this.searching = false,
    this.filter = SearchFilter.all,
  });

  /// The field's text as typed.
  final String text;

  /// What shows below the field. While a newer search runs, the last
  /// results stay on screen ([searching] is true) instead of flickering.
  final SearchView view;

  /// True while a search for [text] is waiting for the debounce or running.
  final bool searching;

  /// Studio's filter chip. Kept while typing; back to [SearchFilter.all]
  /// when the field is cleared or a new search is opened (a recent search,
  /// a link, a genre).
  final SearchFilter filter;

  SearchState _copyWith({
    String? text,
    SearchView? view,
    bool? searching,
    SearchFilter? filter,
  }) => SearchState(
    text: text ?? this.text,
    view: view ?? this.view,
    searching: searching ?? this.searching,
    filter: filter ?? this.filter,
  );
}

/// Typing, clearing and recent searches on the Search screen.
///
/// - Text with words is searched [debounce] after the last change; a
///   result that arrives after a newer change is dropped. Changes that do
///   not change the words (case, accents, spacing, punctuation) search
///   nothing new.
/// - No words: the browse state at once.
/// - Nothing found: "Did you mean" suggestions ([SearchSuggester]).
/// - A search is recorded in "Recent searches" when the person submits it
///   ([submit]), opens one of its results ([rememberSearch]) or picks a
///   recent search ([searchRecent]); not on every keystroke.
/// - A browse tile shows its genre's music ([browseGenre]): the field
///   shows the genre's name, and changing the words searches as usual.
/// - Studio's filter chips ([setFilter]) narrow the results to one group
///   ([filterResults]); the chip stays while typing.
/// - Playing: a song row plays the songs as shown from that song
///   ([playSongs]); the top result's button plays the song, the album, the
///   artist or the playlist ([playTop]).
@riverpod
class SearchScreenController extends _$SearchScreenController {
  /// How long typing must pause before the text is searched.
  static const Duration debounce = Duration(milliseconds: 150);

  Timer? _timer;

  // Counts searches started; a result is shown only if no newer one began.
  int _generation = 0;

  // The words (folded) of the search last started, to skip re-searching.
  String? _searchedKey;

  // The genre shown by [browseGenre], until the words change.
  String? _genre;

  /// True when [text] has words to search for.
  static bool hasWords(String text) => _keyOf(text).isNotEmpty;

  /// Whether [playTop] can play [hit]: a song, an album, an artist, or a
  /// playlist with songs (WI-035; a smart playlist has none until its rules
  /// are evaluated, WI-047).
  static bool canPlay(SearchHit hit) => switch (hit) {
    PlaylistHit(:final playlist) => (playlist.trackCount ?? 0) > 0,
    _ => true,
  };

  @override
  SearchState build() {
    ref.onDispose(() => _timer?.cancel());
    return const SearchState();
  }

  /// The field's text changed to [text].
  void setText(String text) {
    final key = _keyOf(text);
    if (key.isEmpty) {
      _cancelPending();
      state = SearchState(text: text);
      return;
    }
    if (key == _searchedKey) {
      // Same words: the search running or shown already answers them.
      state = state._copyWith(text: text);
      return;
    }
    _timer?.cancel();
    _timer = ref
        .read(searchClockProvider)
        .timer(debounce, () => unawaited(_search(text)));
    _searchedKey = null;
    _genre = null;
    state = SearchState(
      text: text,
      view: state.view is SearchBrowse ? const SearchWaiting() : state.view,
      searching: true,
      filter: state.filter,
    );
  }

  /// A filter chip (Studio): which groups Results shows.
  void setFilter(SearchFilter filter) =>
      state = state._copyWith(filter: filter);

  /// The clear button: back to the browse state.
  void clear() => setText('');

  /// The keyboard's search action: searches at once if the debounce has not
  /// run yet, and records the search.
  Future<void> submit() async {
    if (_keyOf(state.text).isEmpty) return;
    final text = state.text;
    final search = _runPending();
    await _record(text);
    await search;
  }

  /// A result was opened: records the search that found it (not a browse
  /// tile's genre, which was not typed).
  Future<void> rememberSearch() =>
      _genre == null ? _record(state.text) : Future.value();

  /// A recent search was tapped: shows its results at once and moves it to
  /// the top of "Recent searches".
  Future<void> searchRecent(String query) async {
    final search = show(query);
    await _record(query);
    await search;
  }

  /// Shows the results for [query] at once, without recording it (a
  /// results link opened with its query, `results?q=`).
  Future<void> show(String query) {
    _cancelPending();
    if (!hasWords(query)) {
      state = SearchState(text: query);
      return Future.value();
    }
    _startedWaiting(query);
    return _search(query);
  }

  /// A browse tile: the songs (most played first), albums (newest first)
  /// and artists (most tracks first) of [genre], with its name in the field.
  Future<void> browseGenre(String genre) async {
    _cancelPending();
    _startedWaiting(genre);
    final generation = ++_generation;
    _searchedKey = _keyOf(genre);
    _genre = genre;
    SearchView view;
    try {
      final queries = ref.read(collectionQueriesProvider);
      final limits = ref.read(librarySearchProvider).limits;
      final (songs, albums, artists) = await (
        queries.genrePopularTracks(genre, limit: limits.songs).first,
        queries.genreNewAlbums(genre, limit: limits.albums).first,
        queries.genreArtists(genre).first,
      ).wait;
      final results = SearchResults(
        query: genre,
        songs: songs,
        albums: albums,
        artists: artists.take(limits.artists).toList(),
      );
      view = results.isEmpty
          ? SearchNoResults(genre, const [])
          : SearchFound(results, genre: genre);
    } on Object catch (error) {
      view = SearchFailed(genre, error);
    }
    if (!ref.mounted || generation != _generation) return;
    state = state._copyWith(view: view, searching: false);
  }

  /// "Try again" after [SearchFailed]: the same search or genre again.
  Future<void> retry() {
    final genre = _genre;
    if (genre != null) return browseGenre(genre);
    return show(state.text);
  }

  /// A song row: plays [songs] (as shown) from [track], started from
  /// [PlaySource.other] (WI-055); a track no longer among them plays on its
  /// own.
  Future<void> playSongs(List<Track> songs, Track track) async {
    final index = songs.indexWhere((t) => t.id == track.id);
    final controls = ref.read(queueControlsProvider);
    if (index < 0) {
      await controls.playTracks([track], source: PlaySource.other);
    } else {
      await controls.playTracks(
        songs,
        startIndex: index,
        source: PlaySource.other,
      );
    }
  }

  /// The top result's play button: the song; the album's tracks in order;
  /// every track of the artist by album; the playlist's songs in its order,
  /// from the start (WI-035). The queue's source (WI-055) is the album, the
  /// artist or the playlist; a song is [PlaySource.other].
  Future<void> playTop(SearchHit hit) async {
    final queries = ref.read(collectionQueriesProvider);
    final (tracks, source) = switch (hit) {
      SongHit(:final track) => ([track], PlaySource.other),
      AlbumHit(:final album) => (
        await queries.albumTracks(album.id).first,
        AlbumPlaySource(album.id),
      ),
      ArtistHit(:final artist) => (
        await queries.artistTracks(artist.id).first,
        ArtistPlaySource(artist.id),
      ),
      PlaylistHit(:final playlist) => (
        [
          for (final listed in await watchPlaylistTracks(
            ref.read(playlistRepositoryProvider),
            ref.read(trackRepositoryProvider),
            playlist.playlist.id,
          ).first)
            listed.track,
        ],
        PlaylistPlaySource(playlist.playlist.id),
      ),
    };
    if (tracks.isEmpty || !ref.mounted) return;
    await ref.read(queueControlsProvider).playTracks(tracks, source: source);
  }

  void _startedWaiting(String text) {
    state = SearchState(
      text: text,
      view: state.view is SearchBrowse ? const SearchWaiting() : state.view,
      searching: true,
    );
  }

  /// Removes one recent search (its × button).
  Future<void> removeRecent(String query) =>
      ref.read(recentSearchesProvider).remove(query);

  /// "Clear": removes every recent search.
  Future<void> clearRecent() => ref.read(recentSearchesProvider).clear();

  /// Applies a "Did you mean" [suggestion]: the field shows it and its
  /// results come at once.
  Future<void> useSuggestion(String suggestion) async {
    _cancelPending();
    state = state._copyWith(text: suggestion, searching: true);
    await _search(suggestion);
  }

  Future<void> _runPending() {
    final timer = _timer;
    if (timer == null || !timer.isActive) return Future.value();
    timer.cancel();
    return _search(state.text);
  }

  Future<void> _search(String text) async {
    final generation = ++_generation;
    _searchedKey = _keyOf(text);
    _genre = null;
    _timer = null;
    SearchView view;
    try {
      final results = await ref.read(librarySearchProvider).search(text);
      if (results.isEmpty) {
        final suggestions = await ref
            .read(searchSuggesterProvider)
            .suggest(text);
        view = SearchNoResults(text, suggestions);
      } else {
        view = SearchFound(results);
      }
    } on Object catch (error) {
      view = SearchFailed(text, error);
    }
    if (!ref.mounted || generation != _generation) return;
    state = state._copyWith(view: view, searching: false);
  }

  Future<void> _record(String text) async {
    if (_keyOf(text).isEmpty) return;
    await ref
        .read(recentSearchesProvider)
        .record(text, at: ref.read(searchClockProvider).now());
  }

  void _cancelPending() {
    _timer?.cancel();
    _timer = null;
    _generation++;
    _searchedKey = null;
    _genre = null;
  }

  static String _keyOf(String text) => SearchQuery(text).keys.join(' ');
}

/// A browse tile (S-11): a genre in the library and the album whose sleeve
/// the tile shows (null when none of its tracks has an album row).
final class BrowseTile {
  const BrowseTile(this.genre, this.cover);

  final Genre genre;
  final Album? cover;

  @override
  bool operator ==(Object other) =>
      other is BrowseTile && other.genre == genre && other.cover == cover;

  @override
  int get hashCode => Object.hash(genre, cover);

  @override
  String toString() => 'BrowseTile(${genre.name}, ${cover?.title})';
}

/// How many browse tiles Search shows (the artboards draw six).
const int browseTileLimit = 6;

/// The genres Search offers to browse: the [limit] with most tracks (none
/// without tracks), then A to Z.
List<Genre> browseGenres(List<Genre> genres, {int limit = browseTileLimit}) {
  final kept = [
    for (final g in genres)
      if (g.trackCount > 0) g,
  ];
  final keys = {for (final g in kept) g.name: sortKeyOf(g.name)};
  kept.sort((a, b) {
    final order = b.trackCount.compareTo(a.trackCount);
    if (order != 0) return order;
    final byKey = keys[a.name]!.compareTo(keys[b.name]!);
    return byKey != 0 ? byKey : a.name.compareTo(b.name);
  });
  return kept.take(limit).toList();
}

/// The browse tiles (S-11): [browseGenres] of the library, each with the
/// sleeve of its newest album. Follows the library while a scan fills it.
@riverpod
Future<List<BrowseTile>> searchBrowseTiles(Ref ref) async {
  final genres = browseGenres(await ref.watch(libraryGenresProvider.future));
  final covers = await Future.wait([
    for (final g in genres)
      ref.watch(genreNewAlbumsProvider(g.name, limit: 1).future),
  ]);
  return [
    for (final (i, g) in genres.indexed) BrowseTile(g, covers[i].firstOrNull),
  ];
}
