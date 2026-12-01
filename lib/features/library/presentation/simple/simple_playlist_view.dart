import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/list_row.dart';
import '../../domain/media_id.dart';
import '../shared/library_parts.dart';
import '../shared/playlist_controller.dart';
import '../shared/playlist_parts.dart';

/// Simple's Playlist (S-21 `A-S21-Playlist`), WI-035: the 140 px cover
/// (the chosen image, or a mosaic of the first songs' sleeves) beside the
/// title in display-l, the line under it and the songs and length, Play
/// and Shuffle (52 px), then 60 px rows with 48 px sleeves and "more"
/// (Track options, S-34). An app playlist's rows can be dragged to a new
/// place (long press) and swiped away; Liked songs' rows can be swiped away
/// (unliked); a daily mix is read-only.
///
/// Left out for now: the artboard's "More options" (the playlist's options
/// come with editing, WI-035 session 2) and "Add songs" (WI-035 execution
/// log).
///
/// Given its content ([PlaylistPage] feeds it; tests and the comparison
/// screenshots build it with fictional data).
class SimplePlaylistView extends StatelessWidget {
  const SimplePlaylistView({
    super.key,
    required this.content,
    required this.items,
    required this.artworkOf,
    required this.actions,
    required this.canReorder,
    this.chosenCover,
    this.goneIsMix = false,
    this.currentTrackId,
    this.playing = false,
  });

  /// The list; null data when it is gone.
  final AsyncValue<PlaylistContent?> content;

  /// Its songs in the order shown.
  final List<PlaylistItem> items;

  /// The image chosen as the cover; null shows the mosaic of the first
  /// songs' sleeves.
  final ImageProvider? chosenCover;
  final LibraryArtworkOf artworkOf;
  final PlaylistActions actions;
  final bool canReorder;

  /// The route names a daily mix (its gone block has a mix's words).
  final bool goneIsMix;
  final MediaId? currentTrackId;
  final bool playing;

  static const PlaylistLook look = PlaylistLook(
    coverSize: 140,
    buttonsTop: 20,
    buttonSize: OffbeatPillSize.large,
    listGap: 14,
    rowDensity: OffbeatRowDensity.simple,
    trailing: OffbeatTrackTrailing.more,
    dockClearance: dockClearance,
    dockHeight: OffbeatDockGeometry.simpleBarHeight + 2,
  );

  /// The artboard's 120 px of bottom padding, 22 of it the dock's margin.
  static const double dockClearance = 120 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    return PlaylistBody(
      content: content,
      items: items,
      artworkOf: artworkOf,
      actions: actions,
      look: look,
      canReorder: canReorder,
      chosenCover: chosenCover,
      goneIsMix: goneIsMix,
      currentTrackId: currentTrackId,
      playing: playing,
    );
  }
}
