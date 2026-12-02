import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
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

/// Studio's Artist (S-22 `B-S22-Artist`), WI-034: Simple's Artist, tighter
/// (104 px picture, 48 px buttons, 52 px rows with length and "more"),
/// with Follow / Following (= pin to the Library, WI-023) beside Play,
/// Shuffle as an icon button at the end, and "Fans also like": the
/// artists sharing this one's genres on the phone.
///
/// "More options" in the top bar opens the artist's options (WI-039,
/// `CollectionOptionsSheet`, Follow / Unfollow). Left out: "About"
/// (ADR-008: no artist biographies offline; WI-034 execution log).
class StudioArtistView extends StatelessWidget {
  const StudioArtistView({
    super.key,
    required this.artist,
    required this.artworkOf,
    required this.actions,
    this.following = false,
    this.similar = const [],
    this.currentTrackId,
    this.playing = false,
  });

  /// The artist and its lists; null data when the artist is gone.
  final AsyncValue<ArtistContent?> artist;
  final LibraryArtworkOf artworkOf;
  final ArtistActions actions;

  /// Whether the artist is followed (pinned).
  final bool following;

  /// "Fans also like"; the section is left out when empty.
  final List<SimilarArtist> similar;
  final MediaId? currentTrackId;
  final bool playing;

  static const ArtistLook look = ArtistLook(
    pictureSize: 104,
    buttonsTop: 16,
    popularTop: 20,
    rowDensity: OffbeatRowDensity.studio,
    trailing: OffbeatTrackTrailing.both,
    dockClearance: 172 - OffbeatDockGeometry.bottomMargin,
  );

  /// Space between the buttons (`gap: 10px`).
  static const double buttonGap = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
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
            // The shuffle button's 48 px target reaches 2 px into the
            // margin, so its circle ends where the design draws it.
            padding: EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              look.buttonsTop,
              OffbeatSpacing.screenMargin - OffbeatListRow.targetInset,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: buttonGap,
                      runSpacing: buttonGap,
                      children: [
                        OffbeatPillButton(
                          label: l10n.artistPlay,
                          icon: OffbeatIcons.play,
                          iconFilled: true,
                          variant: OffbeatPillVariant.primary,
                          size: OffbeatPillSize.medium,
                          onPressed: playable ? actions.onPlay : null,
                        ),
                        OffbeatPillButton(
                          label: following
                              ? l10n.artistFollowing
                              : l10n.artistFollow,
                          icon: following
                              ? OffbeatIcons.check
                              : OffbeatIcons.plus,
                          size: OffbeatPillSize.medium,
                          onPressed: actions.onToggleFollow,
                        ),
                      ],
                    ),
                  ),
                  OffbeatIconButton(
                    icon: OffbeatIcons.shuffle,
                    semanticLabel: l10n.artistShuffle,
                    color: t.text1,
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
          if (similar.isNotEmpty)
            SliverToBoxAdapter(
              child: ArtistFansShelf(
                artists: similar,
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
