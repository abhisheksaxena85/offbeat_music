import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/media_id.dart';
import '../shared/album_parts.dart';
import '../shared/artist_controller.dart';
import '../shared/artist_parts.dart';
import '../shared/library_parts.dart';

/// Simple's Artist (S-22 `A-S22-Artist`), WI-034: the glow, the 120 px
/// picture (album sleeves: no artist photos on the phone), the name in
/// display-xl with the albums and songs on the phone, Play and Shuffle
/// (52 px), "Popular" (most played songs, 60 px rows with "more"), then
/// the albums shelf.
///
/// "More options" in the top bar opens the artist's options (WI-039,
/// `CollectionOptionsSheet`, Pin / Unpin).
class SimpleArtistView extends StatelessWidget {
  const SimpleArtistView({
    super.key,
    required this.artist,
    required this.artworkOf,
    required this.actions,
    this.currentTrackId,
    this.playing = false,
  });

  /// The artist and its lists; null data when the artist is gone.
  final AsyncValue<ArtistContent?> artist;
  final LibraryArtworkOf artworkOf;
  final ArtistActions actions;
  final MediaId? currentTrackId;
  final bool playing;

  static const ArtistLook look = ArtistLook(
    pictureSize: 120,
    buttonsTop: 20,
    popularTop: 26,
    rowDensity: OffbeatRowDensity.simple,
    trailing: OffbeatTrackTrailing.more,
    dockClearance: 120 - OffbeatDockGeometry.bottomMargin,
  );

  /// Space between Play and Shuffle (`gap: 10px`).
  static const double buttonGap = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = artist.value;
    final playable = content != null && content.tracks.isNotEmpty;
    return CollectionScaffold(
      onBack: actions.onBack,
      onOptions: content == null ? null : actions.onOptions,
      dockClearance: look.dockClearance,
      slivers: [
        if (content != null) ...[
          SliverToBoxAdapter(
            child: ArtistHeader(
              content: content,
              look: look,
              artworkOf: artworkOf,
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              look.buttonsTop,
              OffbeatSpacing.screenMargin,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Wrap(
                spacing: buttonGap,
                runSpacing: buttonGap,
                children: [
                  OffbeatPillButton(
                    label: l10n.artistPlay,
                    icon: OffbeatIcons.play,
                    iconFilled: true,
                    variant: OffbeatPillVariant.primary,
                    onPressed: playable ? actions.onPlay : null,
                  ),
                  OffbeatPillButton(
                    label: l10n.artistShuffle,
                    icon: OffbeatIcons.shuffle,
                    onPressed: playable ? actions.onShuffle : null,
                  ),
                ],
              ),
            ),
          ),
          ...artistPopularSlivers(
            context,
            content: content,
            look: look,
            actions: actions,
            artworkOf: artworkOf,
            currentTrackId: currentTrackId,
            playing: playing,
          ),
          if (content.albums.isNotEmpty)
            SliverToBoxAdapter(
              child: ArtistAlbumsShelf(
                albums: content.albums,
                actions: actions,
                artworkOf: artworkOf,
              ),
            ),
        ] else
          ...collectionStatusSlivers(
            context,
            artist,
            goneTitle: l10n.artistGoneTitle,
            goneBody: l10n.artistGoneBody,
            onRetry: actions.onRetry,
          ),
      ],
    );
  }
}
