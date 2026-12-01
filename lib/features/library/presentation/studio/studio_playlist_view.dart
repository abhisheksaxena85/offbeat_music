import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/list_row.dart';
import '../../domain/media_id.dart';
import '../shared/library_parts.dart';
import '../shared/playlist_controller.dart';
import '../shared/playlist_parts.dart';

/// Studio's Playlist (S-21 `B-S21-Playlist`), WI-035: Simple's Playlist,
/// tighter (120 px cover, 48 px Play and Shuffle, 52 px rows with 40 px
/// sleeves, each song's length and "more"), plus the sort row ("Custom
/// order" and the other orders the list offers; none for a daily mix,
/// whose order is the mix). Songs are dragged only in the playlist's own
/// order.
///
/// Left out: the download button and the collaborators row (ADR-008: no
/// streaming, no accounts), "Find in playlist" and "Select" (not in
/// WI-035's scope), "More options" for now (WI-035 session 2) and "Add
/// songs" (WI-035 execution log).
class StudioPlaylistView extends StatelessWidget {
  const StudioPlaylistView({
    super.key,
    required this.content,
    required this.items,
    required this.artworkOf,
    required this.actions,
    required this.canReorder,
    this.chosenCover,
    this.sort,
    this.goneIsMix = false,
    this.currentTrackId,
    this.playing = false,
  });

  /// The list; null data when it is gone.
  final AsyncValue<PlaylistContent?> content;

  /// Its songs in the order shown ([sort]).
  final List<PlaylistItem> items;

  /// The image chosen as the cover; null shows the mosaic of the first
  /// songs' sleeves.
  final ImageProvider? chosenCover;
  final LibraryArtworkOf artworkOf;
  final PlaylistActions actions;
  final bool canReorder;

  /// The order shown; null hides the sort row (a mix).
  final PlaylistSort? sort;

  /// The route names a daily mix (its gone block has a mix's words).
  final bool goneIsMix;
  final MediaId? currentTrackId;
  final bool playing;

  static const PlaylistLook look = PlaylistLook(
    coverSize: 120,
    buttonsTop: 14,
    buttonSize: OffbeatPillSize.medium,
    listGap: 10,
    rowDensity: OffbeatRowDensity.studio,
    trailing: OffbeatTrackTrailing.both,
    dockClearance: dockClearance,
    dockHeight: dockHeight,
  );

  /// The artboard's 172 px of bottom padding, 22 of it the dock's margin.
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// Studio's dock, edge included (`B-S31-Dock`).
  static const double dockHeight = 128;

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
      sort: sort,
      goneIsMix: goneIsMix,
      currentTrackId: currentTrackId,
      playing: playing,
    );
  }
}
