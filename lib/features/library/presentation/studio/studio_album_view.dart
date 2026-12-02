import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/badge.dart';
import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/record_sleeve.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/media_id.dart';
import '../shared/album_controller.dart';
import '../shared/album_parts.dart';
import '../shared/album_quality.dart';

/// Studio's Album (S-20 `B-S20-Album`), WI-034: Simple's Album, tighter
/// (168 px sleeve over a 152 px record, 48 px Play and Shuffle, 48 px rows:
/// the artboard's 46 raised to the touch target), plus the quality badge
/// after the artist line ([AudioQuality]: format and bit depth or bitrate,
/// when the album's files agree), each row's length and "more" button
/// (Track options, S-34), and "Credits and details" under the tracklist
/// (Track info, S-54, of the album's first song).
///
/// "More options" in the top bar opens the album's options (WI-039,
/// `CollectionOptionsSheet`). Left out: the download button (ADR-008: no
/// streaming, nothing to download) and the album heart (no album likes in
/// v1; WI-034 / WI-039 execution logs);
/// the artboard's release date and record label (not in the files' tags
/// the scan reads), so the credits line is the link alone.
class StudioAlbumView extends StatelessWidget {
  const StudioAlbumView({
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
    sleeveSize: OffbeatRecordSleeve.studioSleeveSize,
    recordSize: OffbeatRecordSleeve.studioRecordSize,
    recordStart: OffbeatRecordSleeve.studioRecordStart,
    titleTop: 16,
    buttonsTop: 14,
    buttonSize: OffbeatPillSize.medium,
    listGap: 10,
    rowDensity: OffbeatRowDensity.studio,
    // `h: 46`, raised to the 48 px target (owner rule).
    rowHeight: OffbeatPressable.minTarget,
    trailing: OffbeatTrackTrailing.both,
    dockClearance: dockClearance,
  );

  /// The artboard's 172 px of bottom padding, 22 of it the dock's margin,
  /// less what the credits link's 48 px target adds under its text.
  static const double dockClearance =
      172 - OffbeatDockGeometry.bottomMargin - AlbumCreditsLink.spaceBelow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = album.value;
    final quality = content == null ? null : AudioQuality.of(content.tracks);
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
              extras: [
                if (quality != null) OffbeatBadge(qualityText(quality, l10n)),
              ],
            ),
          ),
          AlbumTrackList(
            tracks: content.tracks,
            look: look,
            actions: actions,
            currentTrackId: currentTrackId,
            playing: playing,
          ),
          if (content.tracks.isNotEmpty)
            SliverToBoxAdapter(
              child: AlbumCreditsLink(
                onPressed: () => actions.onCredits(content.tracks.first),
              ),
            ),
        ] else
          ...albumStatusSlivers(context, album, actions),
      ],
    );
  }
}

/// The badge's text: "FLAC 24-bit", "MP3 320 kbps", or the format alone.
String qualityText(AudioQuality quality, AppLocalizations l10n) {
  final format = quality.format.label;
  final bits = quality.bitDepth;
  final kbps = quality.kbps;
  if (bits != null) return l10n.albumQualityBitDepth(format, bits);
  if (kbps != null) return l10n.albumQualityBitrate(format, kbps);
  return format;
}

/// "Credits and details" under Studio's tracklist: label type at weight
/// 400 in `text-3`, 14 px under the last row (`padding: 14px 20px 0`), in a
/// 48 px target that starts at the row's end.
class AlbumCreditsLink extends StatelessWidget {
  const AlbumCreditsLink({super.key, required this.onPressed});

  final VoidCallback onPressed;

  /// Space above the text (`padding-top: 14px`).
  static const double spaceAbove = 14;

  /// What the 48 px target reaches under the 16 px line of text.
  static const double spaceBelow = OffbeatPressable.minTarget - spaceAbove - 16;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        offset: -FocusRing.width,
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          color: states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : Colors.transparent,
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            spaceAbove,
            OffbeatSpacing.screenMargin,
            0,
          ),
          alignment: AlignmentDirectional.topStart,
          child: Text(
            AppLocalizations.of(context).albumCredits,
            style: OffbeatType.label.copyWith(
              fontWeight: FontWeight.w400,
              color: colors.tokens.text3,
            ),
          ),
        ),
      ),
    );
  }
}
