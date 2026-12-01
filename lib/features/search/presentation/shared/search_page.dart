import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/routes/route_table.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/media_id.dart';
import '../../../player/data/playback_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/search_providers.dart';
import '../../domain/search_results.dart';
import '../simple/simple_search_results_view.dart';
import '../simple/simple_search_view.dart';
import '../studio/studio_search_results_view.dart';
import '../studio/studio_search_view.dart';
import 'search_parts.dart';
import 'search_screen_controller.dart';

// The Search screens' wiring, once for both modes (ADR-001; WI-032): what
// they read, where taps go. Each mode's layout draws it: `simple/` and
// `studio/`.

/// Where [mode]'s Search tab is; the screens Search opens go below it.
String searchLocation(AppMode mode) => AppRoutes.tab(mode, ShellTab.search);

/// An album sleeve from the artwork cache, or none while it is not ready.
SearchArtworkOf _artworkOf(WidgetRef ref) {
  final files = ref.watch(albumArtworkFilesProvider);
  return files == null ? (_) => null : (id) => FileImage(files(id));
}

/// Search (S-11): the Search tab's page. The field opens Results ready to
/// type; a recent search opens its results; a browse tile opens Results with
/// its genre's music (owner decisions 2026-12-01).
class SearchPage extends ConsumerWidget {
  const SearchPage({super.key, required this.mode});

  final AppMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The Search tab keeps the controller while it exists, so Results and
    // this page share it.
    ref.listen(searchScreenControllerProvider, (_, _) {});
    final controller = ref.read(searchScreenControllerProvider.notifier);
    final recent = ref.watch(recentSearchListProvider).value ?? const [];
    final tiles = ref.watch(searchBrowseTilesProvider).value ?? const [];
    final base = searchLocation(mode);
    final queries = [for (final s in recent) s.query];
    final artworkOf = _artworkOf(ref);
    void openField() {
      controller.clear();
      context.push(ShellScreens.searchResultsUnder(base));
    }

    void openRecent(String query) {
      unawaited(controller.searchRecent(query));
      context.push(ShellScreens.searchResultsUnder(base, query: query));
    }

    void removeRecent(String query) =>
        unawaited(controller.removeRecent(query));
    void clearRecent() => unawaited(controller.clearRecent());

    return switch (mode) {
      // Genre (S-23) is Studio's: Simple's tiles show the genre's music in
      // Results (owner decision 2026-12-01).
      AppMode.simple => SimpleSearchView(
        recent: queries,
        tiles: tiles,
        artworkOf: artworkOf,
        onOpenField: openField,
        onOpenRecent: openRecent,
        onRemoveRecent: removeRecent,
        onClearRecent: clearRecent,
        onOpenTile: (genre) {
          unawaited(controller.browseGenre(genre));
          context.push(ShellScreens.searchResultsUnder(base, genre: genre));
        },
      ),
      AppMode.studio => StudioSearchView(
        recent: queries,
        tiles: tiles,
        artworkOf: artworkOf,
        onOpenField: openField,
        onOpenRecent: openRecent,
        onRemoveRecent: removeRecent,
        onClearRecent: clearRecent,
        onOpenTile: (genre) => context.push(
          ShellScreens.genre.locationUnder(base, {'genre': genre}),
        ),
      ),
    };
  }
}

/// Results (S-12; S-73 No results is its state), at `results?q=` or
/// `results?genre=`. The words in the field are the controller's: opened
/// from Search they are already set; opened from a link ([query], [genre])
/// with no words in the controller, the link's are shown. Opened with
/// neither, the field takes focus. What it opens goes below [base], the tab
/// it was opened in.
class SearchResultsPage extends ConsumerStatefulWidget {
  const SearchResultsPage({
    super.key,
    required this.mode,
    required this.base,
    this.query,
    this.genre,
  });

  final AppMode mode;

  /// The location of the tab Results is in (`/s/search`).
  final String base;
  final String? query;
  final String? genre;

  @override
  ConsumerState<SearchResultsPage> createState() => _SearchResultsPageState();
}

class _SearchResultsPageState extends ConsumerState<SearchResultsPage> {
  late final TextEditingController _text;
  final FocusNode _focus = FocusNode();
  late final bool _autofocus;

  SearchScreenController get _controller =>
      ref.read(searchScreenControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final current = ref.read(searchScreenControllerProvider).text;
    final genre = widget.genre;
    final query = widget.query ?? '';
    if (SearchScreenController.hasWords(current)) {
      _text = TextEditingController(text: current);
      _autofocus = false;
    } else if (genre != null) {
      _text = TextEditingController(text: genre);
      _autofocus = false;
      // Not while the tree builds.
      scheduleMicrotask(() => unawaited(_controller.browseGenre(genre)));
    } else if (SearchScreenController.hasWords(query)) {
      _text = TextEditingController(text: query);
      _autofocus = false;
      scheduleMicrotask(() => unawaited(_controller.show(query)));
    } else {
      _text = TextEditingController();
      _autofocus = true;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _push(String location) => context.push(location);

  /// Records the search, then [then].
  void _opened(void Function() then) {
    unawaited(_controller.rememberSearch());
    then();
  }

  @override
  Widget build(BuildContext context) {
    // The field follows the controller when it changes the words itself (a
    // suggestion, a link).
    ref.listen(searchScreenControllerProvider.select((s) => s.text), (_, text) {
      if (_text.text != text) {
        _text.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    });
    final state = ref.watch(searchScreenControllerProvider);
    final recent = ref.watch(recentSearchListProvider).value ?? const [];
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));
    final base = widget.base;
    final controller = _controller;

    final actions = SearchResultActions(
      onOpenHit: (hit) => _opened(() {
        switch (hit) {
          case SongHit():
            unawaited(controller.playTop(hit));
            return;
          case AlbumHit(:final album):
            _push(
              ShellScreens.album.locationUnder(base, {
                'albumId': album.id.value,
              }),
            );
          case ArtistHit(:final artist):
            _push(
              ShellScreens.artist.locationUnder(base, {
                'artistId': artist.id.value,
              }),
            );
          case PlaylistHit(:final playlist):
            _push(
              ShellScreens.playlist.locationUnder(base, {
                'playlistId': '${playlist.playlist.id}',
              }),
            );
        }
      }),
      onPlayHit: (hit) => SearchScreenController.canPlay(hit)
          ? () => _opened(() => unawaited(controller.playTop(hit)))
          : null,
      onPlaySong: (songs, track) =>
          _opened(() => unawaited(controller.playSongs(songs, track))),
      onTrackOptions: (track) => _opened(
        () => _push(
          ShellScreens.trackOptions.locationUnder(base, {
            'trackId': track.id.value,
          }),
        ),
      ),
      onOpenAlbum: (album) => _opened(
        () => _push(
          ShellScreens.album.locationUnder(base, {'albumId': album.id.value}),
        ),
      ),
      onOpenArtist: (artist) => _opened(
        () => _push(
          ShellScreens.artist.locationUnder(base, {
            'artistId': artist.id.value,
          }),
        ),
      ),
      onOpenPlaylist: (playlist) => _opened(
        () => _push(
          ShellScreens.playlist.locationUnder(base, {
            'playlistId': '${playlist.playlist.id}',
          }),
        ),
      ),
    );

    final queries = [for (final s in recent) s.query];
    final artworkOf = _artworkOf(ref);
    final currentId = current == null ? null : MediaId.tryParse(current);
    void back() => context.canPop()
        ? context.pop()
        : context.go(searchLocation(widget.mode));
    void submitted(String _) => unawaited(controller.submit());
    void clear() {
      controller.clear();
      _focus.requestFocus();
    }

    void suggestion(String s) => unawaited(controller.useSuggestion(s));
    void retry() => unawaited(controller.retry());
    void openRecent(String query) => unawaited(controller.searchRecent(query));
    void removeRecent(String query) =>
        unawaited(controller.removeRecent(query));
    void clearRecent() => unawaited(controller.clearRecent());

    return switch (widget.mode) {
      AppMode.simple => SimpleSearchResultsView(
        textController: _text,
        focusNode: _focus,
        autofocus: _autofocus,
        state: state,
        recent: queries,
        artworkOf: artworkOf,
        actions: actions,
        currentTrackId: currentId,
        playing: playing,
        onBack: back,
        onChanged: controller.setText,
        onSubmitted: submitted,
        onClear: clear,
        onSuggestion: suggestion,
        onRetry: retry,
        onOpenRecent: openRecent,
        onRemoveRecent: removeRecent,
        onClearRecent: clearRecent,
      ),
      AppMode.studio => StudioSearchResultsView(
        textController: _text,
        focusNode: _focus,
        autofocus: _autofocus,
        state: state,
        recent: queries,
        artworkOf: artworkOf,
        actions: actions,
        currentTrackId: currentId,
        playing: playing,
        onBack: back,
        onChanged: controller.setText,
        onSubmitted: submitted,
        onClear: clear,
        onFilter: controller.setFilter,
        onSuggestion: suggestion,
        onRetry: retry,
        onOpenRecent: openRecent,
        onRemoveRecent: removeRecent,
        onClearRecent: clearRecent,
      ),
    };
  }
}
