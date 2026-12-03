import 'package:flutter/material.dart';

import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/artist_collage.dart';
import '../../../../design/components/music/card.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/shelf.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/album.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import 'artist_controller.dart';
import 'library_parts.dart';
import 'song_artwork.dart';
import 'display_names.dart';

// The Artist screen's parts (S-22; WI-034), shared by Simple's and
// Studio's layouts (`simple/simple_artist_view.dart`,
// `studio/studio_artist_view.dart`); each layout sets the sizes
// ([ArtistLook]) and draws its own buttons.

/// What the Artist screen's taps do ([ArtistPage] wires them).
final class ArtistActions {
  const ArtistActions({
    required this.onBack,
    required this.onPlay,
    required this.onShuffle,
    required this.onPlayPopular,
    required this.onTrackOptions,
    required this.onOpenAlbum,
    required this.onOpenArtist,
    required this.onToggleFollow,
    required this.onRetry,
    this.onOptions,
  });

  final VoidCallback onBack;

  /// "More options" in the top bar (WI-039): the artist's options sheet.
  /// Null while the artist is not loaded (no button).
  final VoidCallback? onOptions;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  /// A popular song: plays the popular songs from it.
  final void Function(Track track) onPlayPopular;

  /// A popular song's "more" button: Track options (S-34).
  final void Function(Track track) onTrackOptions;

  /// An album card: the Album (S-20).
  final void Function(MediaId albumId) onOpenAlbum;

  /// A "Fans also like" card (Studio): that artist (S-22).
  final void Function(MediaId artistId) onOpenArtist;

  /// Studio's Follow / Following.
  final VoidCallback onToggleFollow;

  /// "Try again" after the artist failed to load.
  final VoidCallback onRetry;
}

/// The sizes one mode's Artist uses (`gen/s_shared.js` `artist`: A / B).
final class ArtistLook {
  const ArtistLook({
    required this.pictureSize,
    required this.buttonsTop,
    required this.popularTop,
    required this.rowDensity,
    required this.trailing,
    required this.dockClearance,
  });

  /// The artist's picture ([OffbeatArtistCollage]).
  final double pictureSize;

  /// Space between the head and the buttons.
  final double buttonsTop;

  /// Space above "Popular".
  final double popularTop;
  final OffbeatRowDensity rowDensity;
  final OffbeatTrackTrailing trailing;

  /// Space between the content's end and the dock's margin.
  final double dockClearance;
}

/// Gap between the picture and the name (`gap: 16px`).
const double _pictureGap = 16;

/// Gap between the name and the counts (`gap: 6px`).
const double _nameGap = 6;

/// Space under "Popular" (`mb: 4`).
const double _popularBottom = 4;

/// Space above "Albums" (`mt: 20`) and above "Fans also like" (`mt: 22`).
const double _albumsTop = 20;
const double _fansTop = 22;

/// Album cards (`K.card(…, 132)`) and artist cards (`96, true`).
const double _albumCardSize = 132;
const double _artistCardSize = 96;

/// The collage's sleeves: the four newest albums' large thumbnails.
List<ImageProvider?> artistSleeves(
  List<Album> albums,
  LibraryArtworkOf artworkOf,
) => [
  for (final album in albums.take(OffbeatArtistCollage.gridCount))
    artworkOf(album.id, large: true),
];

/// The artist's head: the picture (album sleeves), the name in display-xl
/// and the counts of albums and songs on the phone.
class ArtistHeader extends StatelessWidget {
  const ArtistHeader({
    super.key,
    required this.content,
    required this.look,
    required this.artworkOf,
  });

  final ArtistContent content;
  final ArtistLook look;
  final LibraryArtworkOf artworkOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final artist = content.artist;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s8,
        OffbeatSpacing.screenMargin,
        0,
      ),
      child: Row(
        children: [
          OffbeatArtistCollage(
            sleeves: artistSleeves(content.albums, artworkOf),
            size: look.pictureSize,
          ),
          const SizedBox(width: _pictureGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    displayArtist(artist.name, l10n),
                    style: OffbeatType.displayXl.copyWith(color: t.text1),
                  ),
                ),
                const SizedBox(height: _nameGap),
                Text(
                  l10n.artistInLibrary(artist.albumCount, artist.trackCount),
                  style: OffbeatType.label
                      .copyWith(fontWeight: FontWeight.w400, color: t.text2)
                      .withTabularFigures(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Popular" and the popular songs (sleeve, title, album), the current
/// one in the accent; nothing when the artist has none.
List<Widget> artistPopularSlivers(
  BuildContext context, {
  required ArtistContent content,
  required ArtistLook look,
  required ArtistActions actions,
  required LibraryArtworkOf artworkOf,
  MediaId? currentTrackId,
  bool playing = false,
}) {
  if (content.popular.isEmpty) return const [];
  return [
    SliverToBoxAdapter(
      child: OffbeatSectionHeader(
        title: AppLocalizations.of(context).artistPopular,
        top: look.popularTop,
        bottom: _popularBottom,
      ),
    ),
    SliverList.builder(
      itemCount: content.popular.length,
      itemBuilder: (context, i) {
        final track = content.popular[i];
        return OffbeatTrackRow(
          title: track.title,
          subtitle: track.album,
          artwork: songArtwork(track, artworkOf),
          duration: track.duration,
          trailing: look.trailing,
          current: track.id == currentTrackId,
          playing: playing,
          density: look.rowDensity,
          onTap: () => actions.onPlayPopular(track),
          onMore: () => actions.onTrackOptions(track),
        );
      },
    ),
  ];
}

/// "Albums": a shelf of the artist's albums, newest first, each with its
/// year.
class ArtistAlbumsShelf extends StatelessWidget {
  const ArtistAlbumsShelf({
    super.key,
    required this.albums,
    required this.actions,
    required this.artworkOf,
  });

  final List<Album> albums;
  final ArtistActions actions;
  final LibraryArtworkOf artworkOf;

  @override
  Widget build(BuildContext context) {
    return OffbeatShelf(
      title: AppLocalizations.of(context).artistAlbums,
      headerTop: _albumsTop,
      children: [
        for (final album in albums)
          OffbeatCard(
            title: album.title,
            subtitle: album.year == null ? null : '${album.year}',
            artwork: artworkOf(album.id, large: true),
            size: _albumCardSize,
            onTap: () => actions.onOpenAlbum(album.id),
          ),
      ],
    );
  }
}

/// Studio's "Fans also like": round cards of the artists sharing this
/// one's genres, each pictured by its newest sleeve.
class ArtistFansShelf extends StatelessWidget {
  const ArtistFansShelf({
    super.key,
    required this.artists,
    required this.actions,
    required this.artworkOf,
  });

  final List<SimilarArtist> artists;
  final ArtistActions actions;
  final LibraryArtworkOf artworkOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OffbeatShelf(
      title: l10n.artistFansAlsoLike,
      headerTop: _fansTop,
      children: [
        for (final SimilarArtist(:artist, :newestAlbumId) in artists)
          OffbeatCard(
            title: displayArtist(artist.name, l10n),
            artwork: newestAlbumId == null
                ? null
                : artworkOf(newestAlbumId, large: true),
            size: _artistCardSize,
            round: true,
            onTap: () => actions.onOpenArtist(artist.id),
          ),
      ],
    );
  }
}
