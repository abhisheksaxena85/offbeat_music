import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/record_sleeve.dart';
import '../../domain/media_id.dart';
import '../shared/album_controller.dart';
import '../shared/album_parts.dart';

/// Simple's Album (S-20 `A-S20-Album`), WI-034: the glow, the 200 px
/// sleeve over the record, the title in display-l, the artist link with
/// year, songs and length, Play and Shuffle (52 px), then the tracklist:
/// numbered 52 px rows with each song's length, the current track in the
/// accent with moving bars.
///
/// "More options" in the top bar opens the album's options (WI-039,
/// `CollectionOptionsSheet`). Left out: the album heart (no album likes in
/// v1: likes are per song; WI-034 / WI-039 execution logs).
///
/// Given its content ([AlbumPage] feeds it; tests and the comparison
/// screenshots build it with fictional data).
class SimpleAlbumView extends StatelessWidget {
  const SimpleAlbumView({
    super.key,
    required this.album,
    required this.artwork,
    required this.actions,
    this.currentTrackId,
    this.playing = false,
  });

  /// The album and its tracks; null data when the album is gone.
  final AsyncValue<AlbumContent?> album;

  /// The album's large sleeve; null shows the placeholder.
  final ImageProvider? artwork;
  final AlbumActions actions;
  final MediaId? currentTrackId;
  final bool playing;

  static const AlbumLook look = AlbumLook(
    sleeveSize: OffbeatRecordSleeve.simpleSleeveSize,
    recordSize: OffbeatRecordSleeve.simpleRecordSize,
    recordStart: OffbeatRecordSleeve.simpleRecordStart,
    titleTop: 20,
    buttonsTop: 18,
    buttonSize: OffbeatPillSize.large,
    listGap: 14,
    // 52 px rows (`h: 52`): Studio's row height; a number lead has no
    // sleeve, so only the height differs from Simple's 60.
    rowDensity: OffbeatRowDensity.studio,
    trailing: OffbeatTrackTrailing.duration,
    dockClearance: dockClearance,
  );

  /// The artboard's 120 px of bottom padding, 22 of it the dock's margin.
  static const double dockClearance = 120 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final content = album.value;
    return CollectionScaffold(
      onBack: actions.onBack,
      onOptions: content == null ? null : actions.onOptions,
      dockClearance: look.dockClearance,
      slivers: [
        if (content != null) ...[
          SliverToBoxAdapter(
            child: AlbumHeader(
              content: content,
              artwork: artwork,
              look: look,
              actions: actions,
            ),
          ),
          AlbumTrackList(
            tracks: content.tracks,
            look: look,
            actions: actions,
            currentTrackId: currentTrackId,
            playing: playing,
          ),
        ] else
          ...albumStatusSlivers(context, album, actions),
      ],
    );
  }
}
