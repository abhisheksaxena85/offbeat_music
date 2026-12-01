import 'package:flutter/widgets.dart';

import '../../../../design/components/music/tile.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/domain/album.dart';
import '../../../library/domain/media_id.dart';
import '../../../library/domain/playlist_summary.dart';
import 'home_content.dart';

/// An album's sleeve for Home: small for tiles and rows, large for cards.
typedef HomeArtworkOf = ImageProvider? Function(MediaId albumId, {bool large});

/// "Jump back in" (S-10): [tiles] in two columns 8 apart at the screen
/// margin, as both modes draw it (`A-S10-Home` shows six, `B-S10-Home`
/// four; WI-030, shared since WI-031). Rows are as tall as their taller
/// tile, so a two-line label never clips.
class HomeTileGrid extends StatelessWidget {
  const HomeTileGrid({
    super.key,
    required this.tiles,
    required this.artworkOf,
    required this.likedSongsArtwork,
    required this.onOpenAlbum,
    required this.onOpenLikedSongs,
    this.onOpenPlaylist,
  });

  final List<HomeTile> tiles;
  final HomeArtworkOf artworkOf;

  /// The cover of "Liked songs" (the design's `liked` sleeve).
  final ImageProvider likedSongsArtwork;
  final ValueChanged<Album> onOpenAlbum;
  final VoidCallback onOpenLikedSongs;

  /// Opens an app playlist's tile (WI-055); null leaves it without an
  /// action (S-06's previews show no playlist).
  final ValueChanged<PlaylistSummary>? onOpenPlaylist;

  static const int columns = 2;
  static const double gap = OffbeatSpacing.s8;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tile(HomeTile tile) => switch (tile) {
      HomeAlbumTile(:final album) => OffbeatTile(
        label: album.title,
        artwork: artworkOf(album.id),
        onTap: () => onOpenAlbum(album),
      ),
      // No cover yet, as the Library's playlist rows (WI-033): the tile's
      // placeholder.
      HomePlaylistTile(:final playlist) => OffbeatTile(
        label: playlist.playlist.name,
        artwork: null,
        onTap: onOpenPlaylist == null ? null : () => onOpenPlaylist!(playlist),
      ),
      HomeLikedSongsTile() => OffbeatTile(
        label: l10n.likedSongs,
        artwork: likedSongsArtwork,
        onTap: onOpenLikedSongs,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i += columns) ...[
            if (i > 0) const SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + columns; j++) ...[
                    if (j > i) const SizedBox(width: gap),
                    Expanded(
                      child: j < tiles.length
                          ? tile(tiles[j])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
