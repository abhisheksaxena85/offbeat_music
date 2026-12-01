import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/domain/media_id.dart';
import '../shared/search_parts.dart';
import '../shared/search_screen_controller.dart';
import 'simple_search_view.dart';

/// Simple's Results (S-12 `A-S12-Results`, S-73 `A-S73-NoResults`), WI-032:
/// "Back to search" and the field, then by [state]: the recent searches
/// (no words yet), nothing (the first search still running), the result
/// sections, No results with "Did you mean", or the error block with "Try
/// again". Given its content ([SearchResultsPage] feeds it; tests and the
/// comparison screenshots build it with fictional data).
class SimpleSearchResultsView extends StatelessWidget {
  const SimpleSearchResultsView({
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
  final ValueChanged<String> onSuggestion;
  final VoidCallback onRetry;
  final ValueChanged<String> onOpenRecent;
  final ValueChanged<String> onRemoveRecent;
  final VoidCallback onClearRecent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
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
      SearchFound(:final results) => searchResultSections(
        context,
        results: results,
        actions: actions,
        artworkOf: artworkOf,
        density: OffbeatRowDensity.simple,
        currentTrackId: currentTrackId,
        playing: playing,
      ),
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
              bottom: SimpleSearchView.bottomPaddingOf(context),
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
