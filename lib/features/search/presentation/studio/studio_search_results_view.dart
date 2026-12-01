import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/chips.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/domain/media_id.dart';
import '../shared/search_parts.dart';
import '../shared/search_screen_controller.dart';
import 'studio_search_view.dart';

/// Studio's Results (S-12 `B-S12-Results`, S-73 `B-S73-NoResults`),
/// WI-032: "Back to search" and the field; with results, the filter chips
/// (All, Songs, Albums, Artists, Playlists, Lyrics) and the sections in
/// Studio's density, songs with their length; otherwise as Simple: the
/// recent searches (no words), nothing (the first search running), No
/// results, or the error block. Given its content ([SearchResultsPage]
/// feeds it; tests and the comparison screenshots build it with fictional
/// data).
class StudioSearchResultsView extends StatelessWidget {
  const StudioSearchResultsView({
    super.key,
    required this.textController,
    required this.state,
    required this.recent,
    required this.artworkOf,
    required this.actions,
    required this.onBack,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilter,
    required this.onSuggestion,
    required this.onRetry,
    required this.onOpenRecent,
    required this.onRemoveRecent,
    required this.onClearRecent,
    this.focusNode,
    this.autofocus = false,
    this.currentTrackId,
    this.playing = false,
  });

  final TextEditingController textController;
  final FocusNode? focusNode;

  /// Opened from the field (S-11): the keyboard comes up at once.
  final bool autofocus;

  final SearchState state;

  /// Recent searches, shown while the field has no words.
  final List<String> recent;
  final SearchArtworkOf artworkOf;
  final SearchResultActions actions;

  /// The track in the player: its row is marked (title in the accent).
  final MediaId? currentTrackId;
  final bool playing;

  final VoidCallback onBack;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final ValueChanged<SearchFilter> onFilter;
  final ValueChanged<String> onSuggestion;
  final VoidCallback onRetry;
  final ValueChanged<String> onOpenRecent;
  final ValueChanged<String> onRemoveRecent;
  final VoidCallback onClearRecent;

  /// The chips' 48 px targets reach 2 px beyond the drawn 44 px box above
  /// and below, so the gaps around the row (`margin-top: 10px`, the next
  /// heading's 14) give up 2 each and the pills sit where drawn.
  static const double _chipReach =
      (OffbeatPressable.minTarget - OffbeatChip.height - 8) / 2;
  static const double chipsTop = 10 - _chipReach;
  static const double headingAfterChips = 14 - _chipReach;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    String label(SearchFilter filter) => switch (filter) {
      SearchFilter.all => l10n.searchFilterAll,
      SearchFilter.songs => l10n.searchSongs,
      SearchFilter.albums => l10n.searchAlbums,
      SearchFilter.artists => l10n.searchArtists,
      SearchFilter.playlists => l10n.searchPlaylists,
      SearchFilter.lyrics => l10n.searchFilterLyrics,
    };
    final List<Widget> body = switch (state.view) {
      SearchBrowse() => [
        if (recent.isNotEmpty)
          RecentSearchSection(
            queries: recent,
            onOpen: onOpenRecent,
            onRemove: onRemoveRecent,
            onClearAll: onClearRecent,
          ),
      ],
      SearchWaiting() => const [],
      SearchFound(:final results) => [
        const SizedBox(height: chipsTop),
        OffbeatChipRow(
          chips: [
            for (final filter in SearchFilter.values)
              OffbeatChip(
                label: label(filter),
                selected: state.filter == filter,
                onPressed: () => onFilter(filter),
              ),
          ],
        ),
        ...searchResultSections(
          context,
          results: filterResults(results, state.filter),
          actions: actions,
          artworkOf: artworkOf,
          density: OffbeatRowDensity.studio,
          currentTrackId: currentTrackId,
          playing: playing,
          songLengths: true,
          firstTop: headingAfterChips,
        ),
      ],
      SearchNoResults(:final query, :final suggestions) => [
        SearchNoResultsBlock(
          query: query,
          suggestions: suggestions,
          onSuggestion: onSuggestion,
        ),
      ],
      SearchFailed() => [
        OffbeatEmptyState.error(
          title: l10n.errorStateTitle,
          body: l10n.errorStateBody,
          actions: [
            OffbeatPillButton(
              label: l10n.errorStateRetry,
              onPressed: onRetry,
              variant: OffbeatPillVariant.primary,
            ),
          ],
        ),
      ],
    };

    return ColoredBox(
      color: c.bg,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top,
              bottom: StudioSearchView.bottomPaddingOf(context),
            ),
            sliver: SliverList.list(
              children: [
                SearchFieldRow(
                  controller: textController,
                  focusNode: focusNode,
                  autofocus: autofocus,
                  onBack: onBack,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  onClear: onClear,
                ),
                ...body,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
