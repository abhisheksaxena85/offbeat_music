import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/chips.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/controls/text_field.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/top_result_card.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/domain/album.dart';
import '../../../library/domain/artist.dart';
import '../../../library/domain/media_id.dart';
import '../../../library/domain/playlist_summary.dart';
import '../../../library/domain/track.dart';
import '../../domain/search_results.dart';
import '../../../library/presentation/shared/song_artwork.dart';
import '../../../library/presentation/shared/display_names.dart';

// Parts of the Search screens that both modes draw (WI-032; `s_shared.js`
// `search`, `results`, `noResults`): the field row with its back and clear
// buttons, recent search rows, the result sections and the No results
// block. Each mode's layout places them; sizes that differ by mode come in
// as a row density.

/// An album's sleeve for Search (null shows the placeholder).
typedef SearchArtworkOf = ImageProvider? Function(MediaId albumId);

/// The results row (S-12, S-73): "Back to search" and the field with
/// "Clear search" while it has text (`padding: 4px 20px 0 8px`; the back
/// button's 48 px target takes 2 of the padding around its 44 px circle).
class SearchFieldRow extends StatelessWidget {
  const SearchFieldRow({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    this.focusNode,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final VoidCallback onBack;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  static const EdgeInsets padding = EdgeInsets.fromLTRB(6, 2, 20, 0);
  static const double clearIconSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          OffbeatIconButton(
            icon: OffbeatIcons.chevronLeft,
            semanticLabel: l10n.searchBack,
            onPressed: onBack,
            color: c.text1,
          ),
          Expanded(
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => OffbeatTextField(
                hintText: l10n.searchFieldHint,
                semanticLabel: l10n.searchFieldLabel,
                controller: controller,
                focusNode: focusNode,
                autofocus: autofocus,
                margin: EdgeInsets.zero,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                trailing: value.text.isEmpty
                    ? null
                    : OffbeatIconButton(
                        icon: OffbeatIcons.x,
                        semanticLabel: l10n.searchClear,
                        iconSize: clearIconSize,
                        color: c.text2,
                        onPressed: onClear,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Recent" with its "Clear" link and one row per search (S-11): a clock,
/// the query, and a × that removes it (`min-height: 48px`,
/// `padding: 0 12px 0 20px`, gap 4; the link part has gap 12).
class RecentSearchSection extends StatelessWidget {
  const RecentSearchSection({
    super.key,
    required this.queries,
    required this.onOpen,
    required this.onRemove,
    required this.onClearAll,
    this.top = 24,
  });

  final List<String> queries;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onRemove;
  final VoidCallback onClearAll;

  /// Space above the heading (`mt: 24`).
  final double top;

  static const double rowHeight = 48;
  static const double iconSize = 20;
  static const double removeIconSize = 18;
  static const double iconGap = OffbeatSpacing.s12;

  /// Right padding: the design's 12 less the 2 px the × button's 48 px
  /// target reaches beyond its 44 px circle.
  static const double endPadding = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OffbeatSectionHeader(
          title: l10n.searchRecent,
          linkLabel: l10n.searchClearRecent,
          linkSemanticLabel: l10n.searchClearRecentLabel,
          onLink: onClearAll,
          top: top,
          bottom: 4,
        ),
        for (final query in queries)
          Padding(
            padding: const EdgeInsets.only(right: endPadding),
            child: Row(
              children: [
                Expanded(
                  child: OffbeatPressable(
                    onPressed: () => onOpen(query),
                    isLink: true,
                    minSize: const Size(OffbeatPressable.minTarget, rowHeight),
                    builder: (context, states) => FocusRing(
                      visible: states.contains(WidgetState.focused),
                      radius: 0,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: rowHeight),
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: OffbeatSpacing.screenMargin,
                          ),
                          child: Row(
                            children: [
                              OffbeatIcon(
                                OffbeatIcons.clock,
                                size: iconSize,
                                color: c.text3,
                              ),
                              const SizedBox(width: iconGap),
                              Expanded(
                                child: Text(
                                  query,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: OffbeatType.bodyL.copyWith(
                                    fontWeight: FontWeight.w400,
                                    color: c.text1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4 - OffbeatListRow.targetInset),
                OffbeatIconButton(
                  icon: OffbeatIcons.x,
                  semanticLabel: l10n.searchRemoveRecent(query),
                  iconSize: removeIconSize,
                  color: c.text3,
                  onPressed: () => onRemove(query),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// What a result tap does; each mode's page fills it in.
final class SearchResultActions {
  const SearchResultActions({
    required this.onOpenHit,
    required this.onPlayHit,
    required this.onPlaySong,
    required this.onTrackOptions,
    required this.onOpenAlbum,
    required this.onOpenArtist,
    required this.onOpenPlaylist,
  });

  /// Opens the top result (a song plays).
  final ValueChanged<SearchHit> onOpenHit;

  /// The top result's play button; null when [hit] cannot be played.
  final VoidCallback? Function(SearchHit hit) onPlayHit;

  /// A song or lyric row: plays the song in [List] from [Track].
  final void Function(List<Track> songs, Track track) onPlaySong;
  final ValueChanged<Track> onTrackOptions;
  final ValueChanged<Album> onOpenAlbum;
  final ValueChanged<Artist> onOpenArtist;
  final ValueChanged<PlaylistSummary> onOpenPlaylist;
}

/// The result sections (S-12) as a list of widgets, in the design's order
/// with the groups it leaves out added after it: Top result, Songs, In the
/// lyrics, Artists, Albums, Playlists. Empty groups are left out. Spacing
/// as `A-S12-Results`: headings 22 / 18 above, 12 below the top result's
/// heading, 4 below the others.
List<Widget> searchResultSections(
  BuildContext context, {
  required SearchResults results,
  required SearchResultActions actions,
  required SearchArtworkOf artworkOf,
  required OffbeatRowDensity density,
  MediaId? currentTrackId,
  bool playing = false,
  bool songLengths = false,
  double firstTop = 22,
}) {
  final l10n = AppLocalizations.of(context);
  final c = Theme.of(context).extension<OffbeatColors>()!;
  final sections = <Widget>[];
  var first = true;
  double top(double later) {
    final value = first ? firstTop : later;
    first = false;
    return value;
  }

  Widget chevron() => ExcludeSemantics(
    child: SizedBox.square(
      dimension: OffbeatPressable.minTarget,
      child: Center(
        child: OffbeatIcon(OffbeatIcons.chevronRight, size: 20, color: c.text3),
      ),
    ),
  );

  final hit = results.top;
  if (hit != null) {
    final (title, subtitle, artwork, round) = switch (hit) {
      SongHit(:final track) => (
        track.title,
        l10n.searchSongBy(displayArtist(track.artist, l10n)),
        songArtwork(track, artworkOf),
        false,
      ),
      AlbumHit(:final album) => (
        album.title,
        l10n.searchAlbumBy(displayArtist(album.artist, l10n)),
        artworkOf(album.id),
        false,
      ),
      ArtistHit(:final artist) => (
        displayArtist(artist.name, l10n),
        l10n.searchArtist,
        null,
        true,
      ),
      PlaylistHit(:final playlist) => (
        playlist.playlist.name,
        l10n.searchPlaylist,
        null,
        false,
      ),
    };
    sections
      ..add(OffbeatSectionHeader(title: l10n.searchTopResult, top: top(22)))
      ..add(
        OffbeatTopResultCard(
          title: title,
          subtitle: subtitle,
          artwork: artwork,
          round: round,
          playLabel: l10n.searchPlayResult(title),
          onTap: () => actions.onOpenHit(hit),
          onPlay: actions.onPlayHit(hit),
        ),
      );
  }

  // A lyric match: the line under the title, the words highlighted.
  Widget lyricRow(LyricMatch match) {
    final track = match.track;
    return OffbeatListRow(
      title: track.title,
      subtitle: match.line.text,
      subtitleHighlights: [
        for (final h in match.line.highlights)
          TextRange(start: h.start, end: h.end),
      ],
      lead: OffbeatArtwork(
        image: songArtwork(track, artworkOf),
        size: density.sleeveSize,
      ),
      current: track.id == currentTrackId,
      density: density,
      onTap: () => actions.onPlaySong([track], track),
      trailing: OffbeatIconButton(
        icon: OffbeatIcons.ellipsis,
        semanticLabel: l10n.trackMoreOptions(track.title),
        iconSize: OffbeatTrackRow.moreIconSize,
        color: c.text2,
        onPressed: () => actions.onTrackOptions(track),
      ),
    );
  }

  if (results.songs.isNotEmpty) {
    sections.add(
      OffbeatSectionHeader(title: l10n.searchSongs, top: top(22), bottom: 4),
    );
    for (final track in results.songs) {
      sections.add(
        OffbeatTrackRow(
          title: track.title,
          subtitle: displayArtist(track.artist, l10n),
          artwork: songArtwork(track, artworkOf),
          duration: track.duration,
          trailing: songLengths
              ? OffbeatTrackTrailing.both
              : OffbeatTrackTrailing.more,
          current: track.id == currentTrackId,
          playing: playing,
          density: density,
          onTap: () => actions.onPlaySong(results.songs, track),
          onMore: () => actions.onTrackOptions(track),
        ),
      );
    }
  }
  if (results.lyrics.isNotEmpty) {
    sections.add(
      OffbeatSectionHeader(
        title: l10n.searchInTheLyrics,
        top: top(18),
        bottom: 4,
      ),
    );
    for (final match in results.lyrics) {
      sections.add(lyricRow(match));
    }
  }
  if (results.artists.isNotEmpty) {
    sections.add(
      OffbeatSectionHeader(title: l10n.searchArtists, top: top(18), bottom: 4),
    );
    for (final artist in results.artists) {
      sections.add(
        OffbeatListRow(
          title: displayArtist(artist.name, l10n),
          subtitle: l10n.searchArtist,
          lead: OffbeatArtwork.artist(image: null, size: density.sleeveSize),
          density: density,
          onTap: () => actions.onOpenArtist(artist),
          trailing: chevron(),
        ),
      );
    }
  }
  if (results.albums.isNotEmpty) {
    sections.add(
      OffbeatSectionHeader(title: l10n.searchAlbums, top: top(18), bottom: 4),
    );
    for (final album in results.albums) {
      sections.add(
        OffbeatListRow(
          title: album.title,
          subtitle: l10n.searchAlbumBy(displayArtist(album.artist, l10n)),
          lead: OffbeatArtwork(
            image: artworkOf(album.id),
            size: density.sleeveSize,
          ),
          density: density,
          onTap: () => actions.onOpenAlbum(album),
          trailing: chevron(),
        ),
      );
    }
  }
  if (results.playlists.isNotEmpty) {
    sections.add(
      OffbeatSectionHeader(
        title: l10n.searchPlaylists,
        top: top(18),
        bottom: 4,
      ),
    );
    for (final playlist in results.playlists) {
      final count = playlist.trackCount;
      sections.add(
        OffbeatListRow(
          title: playlist.playlist.name,
          subtitle: count == null
              ? l10n.searchPlaylist
              : l10n.searchPlaylistSongs(count),
          lead: OffbeatArtwork(image: null, size: density.sleeveSize),
          density: density,
          onTap: () => actions.onOpenPlaylist(playlist),
          trailing: chevron(),
        ),
      );
    }
  }
  return sections;
}

/// No results (S-73): "No matches for “…”" in display-m, "Did you mean"
/// with a selected chip per suggestion, and three tips
/// (`padding: 44px 20px 0`, gap 12; the tips 16 below, 32 px lines with a
/// 6 px `text-3` dot).
class SearchNoResultsBlock extends StatelessWidget {
  const SearchNoResultsBlock({
    super.key,
    required this.query,
    required this.suggestions,
    required this.onSuggestion,
  });

  final String query;
  final List<String> suggestions;
  final ValueChanged<String> onSuggestion;

  static const EdgeInsets padding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    44,
    OffbeatSpacing.screenMargin,
    0,
  );
  static const double gap = OffbeatSpacing.s12;
  static const double tipsTop = OffbeatSpacing.s16;
  static const double tipGap = 2;
  static const double tipHeight = 32;
  static const double dotSize = 6;
  static const double dotMargin = 7;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    Widget tip(String text) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: tipHeight),
      child: Row(
        children: [
          Container(
            width: dotSize,
            height: dotSize,
            margin: const EdgeInsets.symmetric(horizontal: dotMargin),
            decoration: ShapeDecoration(
              color: c.text3,
              shape: const CircleBorder(),
            ),
          ),
          const SizedBox(width: gap),
          Expanded(
            child: Text(text, style: OffbeatType.body.copyWith(color: c.text2)),
          ),
        ],
      ),
    );
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.searchNoMatches(query),
              style: OffbeatType.displayM.copyWith(color: c.text1),
            ),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: gap),
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: OffbeatSpacing.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.searchDidYouMean,
                    style: OffbeatType.bodyL.copyWith(
                      fontWeight: FontWeight.w400,
                      color: c.text2,
                    ),
                  ),
                  for (final suggestion in suggestions)
                    // A chip keeps its label on one line; one wider than
                    // the screen (large text) scrolls instead of being cut.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth,
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: OffbeatChip(
                          label: suggestion,
                          selected: true,
                          onPressed: () => onSuggestion(suggestion),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: gap + tipsTop),
          tip(l10n.searchTipSpelling),
          const SizedBox(height: tipGap),
          tip(l10n.searchTipLyric),
          const SizedBox(height: tipGap),
          tip(l10n.searchTipArtistAlbum),
        ],
      ),
    );
  }
}

/// S-11's search field: drawn as the field, it opens Results to type in
/// (owner decision 2026-12-01). Read as the "Search" button.
class SearchFieldButton extends StatelessWidget {
  const SearchFieldButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: OffbeatPressable(
        onPressed: onPressed,
        semanticLabel: l10n.searchFieldLabel,
        semanticHint: l10n.searchFieldHint,
        excludeChildSemantics: true,
        builder: (context, states) => FocusRing(
          visible: states.contains(WidgetState.focused),
          radius: OffbeatRadii.input,
          child: ExcludeFocus(
            child: IgnorePointer(
              child: OffbeatTextField(
                hintText: l10n.searchFieldHint,
                semanticLabel: l10n.searchFieldLabel,
                margin: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
