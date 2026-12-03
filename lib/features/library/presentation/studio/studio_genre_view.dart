import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/chips.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/card.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/shelf.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/shared/home_moods.dart';
import '../../domain/album.dart';
import '../../domain/artist.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import '../shared/album_parts.dart';
import '../shared/genre_controller.dart';
import '../shared/library_parts.dart';
import '../shared/song_artwork.dart';
import '../shared/display_names.dart';

/// What the Genre screen's taps do ([GenrePage] wires them).
final class GenreActions {
  const GenreActions({
    required this.onBack,
    required this.onPlayPopular,
    required this.onTrackOptions,
    required this.onOpenAlbum,
    required this.onOpenArtist,
    required this.onRetry,
  });

  final VoidCallback onBack;

  /// A popular song: plays the popular songs from it.
  final void Function(Track track) onPlayPopular;

  /// A popular song's "more" button: Track options (S-34).
  final void Function(Track track) onTrackOptions;

  /// An album card: the Album (S-20).
  final void Function(MediaId albumId) onOpenAlbum;

  /// An artist card: the Artist (S-22).
  final void Function(MediaId artistId) onOpenArtist;

  /// "Try again" after the genre failed to load.
  final VoidCallback onRetry;
}

/// Studio's Genre and mood (S-23 `B-S23-Genre`), WI-045: the top bar
/// (Back), the name in display-m with a line under it (a mood's sentence,
/// or a genre's artists and songs), the chips New / Popular / Artists, then
/// "New albums" (132 px cards) and "Popular songs" (Studio rows with
/// length and "more"). A chip on shows its list alone: the albums, twenty
/// popular songs, or the artists (round cards). The glow behind is the
/// genre's colour ([GenrePage]).
///
/// Left out (ADR-008): the "Playlists" chip and shelf (editorial
/// playlists).
class StudioGenreView extends StatefulWidget {
  const StudioGenreView({
    super.key,
    required this.genre,
    required this.artworkOf,
    required this.actions,
    this.currentTrackId,
    this.playing = false,
  });

  /// The genre and its lists; null data when it is gone.
  final AsyncValue<GenreContent?> genre;
  final LibraryArtworkOf artworkOf;
  final GenreActions actions;
  final MediaId? currentTrackId;
  final bool playing;

  /// Space for the dock (`padding-bottom: 172px` less its 22 px margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// The chips' 48 px targets reach 2 px beyond the drawn 44 px box above
  /// and below, so the gaps around the row give up 2 each and the pills sit
  /// where drawn.
  static const double chipReach =
      (OffbeatPressable.minTarget - OffbeatChip.height - 8) / 2;

  /// The title block (`padding: 0 20px 12px`, `gap: 6px`).
  static const double titleBottom = 12;
  static const double titleGap = 6;

  /// Space above the first heading (`mt: 18`), the next ones (`mt: 20`),
  /// under "Popular songs" (`mb: 4`).
  static const double firstHeadingTop = 18;
  static const double headingTop = 20;
  static const double popularBottom = 4;

  /// Album cards (`K.card(…, 132)`) and artist cards (round, 96).
  static const double albumCardSize = 132;
  static const double artistCardSize = 96;

  @override
  State<StudioGenreView> createState() => _StudioGenreViewState();
}

class _StudioGenreViewState extends State<StudioGenreView> {
  GenreFilter? _filter;

  void _toggle(GenreFilter filter) =>
      setState(() => _filter = _filter == filter ? null : filter);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = widget.genre.value;
    return CollectionScaffold(
      onBack: widget.actions.onBack,
      dockClearance: StudioGenreView.dockClearance,
      slivers: [
        if (content != null) ...[
          SliverToBoxAdapter(child: _Title(content: content)),
          if (content.isEmpty)
            SliverToBoxAdapter(
              child: OffbeatEmptyState(
                title: l10n.genreMoodEmptyTitle,
                body: l10n.genreMoodEmptyBody,
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: OffbeatChipRow(
                chips: [
                  for (final filter in GenreFilter.values)
                    OffbeatChip(
                      label: switch (filter) {
                        GenreFilter.newAlbums => l10n.genreFilterNew,
                        GenreFilter.popular => l10n.genreFilterPopular,
                        GenreFilter.artists => l10n.genreFilterArtists,
                      },
                      selected: _filter == filter,
                      onPressed: () => _toggle(filter),
                    ),
                ],
              ),
            ),
            ..._sections(context, content),
          ],
        ] else
          ...collectionStatusSlivers(
            context,
            widget.genre,
            goneTitle: l10n.genreGoneTitle,
            goneBody: l10n.genreGoneBody,
            onRetry: widget.actions.onRetry,
          ),
      ],
    );
  }

  List<Widget> _sections(BuildContext context, GenreContent content) {
    final filter = _filter;
    final sections = <Widget Function(double top)>[
      if ((filter == null || filter == GenreFilter.newAlbums) &&
          content.albums.isNotEmpty)
        (top) => SliverToBoxAdapter(
          child: _AlbumsShelf(
            albums: content.albums,
            top: top,
            artworkOf: widget.artworkOf,
            onOpen: widget.actions.onOpenAlbum,
          ),
        ),
      if ((filter == null || filter == GenreFilter.popular) &&
          content.popular.isNotEmpty)
        (top) => _PopularSongs(
          tracks: filter == null
              ? content.popular.take(genrePopularLimit).toList()
              : content.popular,
          top: top,
          artworkOf: widget.artworkOf,
          actions: widget.actions,
          currentTrackId: widget.currentTrackId,
          playing: widget.playing,
        ),
      if (filter == GenreFilter.artists && content.artists.isNotEmpty)
        (top) => SliverToBoxAdapter(
          child: _ArtistsShelf(
            artists: content.artists,
            albums: content.albums,
            top: top,
            artworkOf: widget.artworkOf,
            onOpen: widget.actions.onOpenArtist,
          ),
        ),
    ];
    return [
      for (final (i, section) in sections.indexed)
        section(
          i == 0
              ? StudioGenreView.firstHeadingTop - StudioGenreView.chipReach
              : StudioGenreView.headingTop,
        ),
    ];
  }
}

/// The name in display-m and the line under it.
class _Title extends StatelessWidget {
  const _Title({required this.content});

  final GenreContent content;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final (title, line) = switch (content.subject) {
      GenreTagSubject(:final name) => (
        name,
        l10n.genreInLibrary(content.artists.length, content.songCount),
      ),
      GenreMoodSubject(:final mood) => switch (mood) {
        HomeMood.focus => (l10n.homeMoodFocus, l10n.genreMoodFocusBody),
        HomeMood.energy => (l10n.homeMoodEnergy, l10n.genreMoodEnergyBody),
        HomeMood.unwind => (l10n.homeMoodUnwind, l10n.genreMoodUnwindBody),
        HomeMood.commute => (l10n.homeMoodCommute, l10n.genreMoodCommuteBody),
      },
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        0,
        OffbeatSpacing.screenMargin,
        StudioGenreView.titleBottom - StudioGenreView.chipReach,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: OffbeatType.displayM.copyWith(color: t.text1),
            ),
          ),
          const SizedBox(height: StudioGenreView.titleGap),
          Text(
            line,
            style: OffbeatType.body
                .copyWith(color: t.text2)
                .withTabularFigures(),
          ),
        ],
      ),
    );
  }
}

/// "New albums": cards with title and artist.
class _AlbumsShelf extends StatelessWidget {
  const _AlbumsShelf({
    required this.albums,
    required this.top,
    required this.artworkOf,
    required this.onOpen,
  });

  final List<Album> albums;
  final double top;
  final LibraryArtworkOf artworkOf;
  final void Function(MediaId albumId) onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OffbeatShelf(
      title: l10n.genreNewAlbums,
      headerTop: top,
      children: [
        for (final album in albums)
          OffbeatCard(
            title: album.title,
            subtitle: displayArtist(album.artist, l10n),
            artwork: artworkOf(album.id, large: true),
            size: StudioGenreView.albumCardSize,
            onTap: () => onOpen(album.id),
          ),
      ],
    );
  }
}

/// "Popular songs": Studio rows (sleeve, title, artist, length, "more"),
/// the current one in the accent.
class _PopularSongs extends StatelessWidget {
  const _PopularSongs({
    required this.tracks,
    required this.top,
    required this.artworkOf,
    required this.actions,
    required this.currentTrackId,
    required this.playing,
  });

  final List<Track> tracks;
  final double top;
  final LibraryArtworkOf artworkOf;
  final GenreActions actions;
  final MediaId? currentTrackId;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: OffbeatSectionHeader(
            title: l10n.genrePopularSongs,
            top: top,
            bottom: StudioGenreView.popularBottom,
          ),
        ),
        SliverList.builder(
          itemCount: tracks.length,
          itemBuilder: (context, i) {
            final track = tracks[i];
            return OffbeatTrackRow(
              title: track.title,
              subtitle: displayArtist(track.artist, l10n),
              artwork: songArtwork(track, artworkOf),
              duration: track.duration,
              trailing: OffbeatTrackTrailing.both,
              current: track.id == currentTrackId,
              playing: playing,
              density: OffbeatRowDensity.studio,
              onTap: () => actions.onPlayPopular(track),
              onMore: () => actions.onTrackOptions(track),
            );
          },
        ),
      ],
    );
  }
}

/// "Artists" (under the Artists chip): round cards, each pictured by its
/// newest album in this genre when there is one.
class _ArtistsShelf extends StatelessWidget {
  const _ArtistsShelf({
    required this.artists,
    required this.albums,
    required this.top,
    required this.artworkOf,
    required this.onOpen,
  });

  final List<Artist> artists;
  final List<Album> albums;
  final double top;
  final LibraryArtworkOf artworkOf;
  final void Function(MediaId artistId) onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pictures = <MediaId, MediaId>{};
    for (final album in albums) {
      pictures.putIfAbsent(album.artistId, () => album.id);
    }
    return OffbeatShelf(
      title: l10n.genreArtists,
      headerTop: top,
      children: [
        for (final artist in artists)
          OffbeatCard(
            title: displayArtist(artist.name, l10n),
            artwork: switch (pictures[artist.id]) {
              final albumId? => artworkOf(albumId, large: true),
              null => null,
            },
            size: StudioGenreView.artistCardSize,
            round: true,
            onTap: () => onOpen(artist.id),
          ),
      ],
    );
  }
}
