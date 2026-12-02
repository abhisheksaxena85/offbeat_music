import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/glow.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/record_sleeve.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import 'album_controller.dart';

// The Album screen's parts (S-20; WI-034), shared by Simple's and Studio's
// layouts (`simple/simple_album_view.dart`, `studio/`); each layout sets
// the sizes ([AlbumLook]) and adds its own extras.

/// What the Album screen's taps do ([AlbumPage] wires them).
final class AlbumActions {
  const AlbumActions({
    required this.onBack,
    required this.onOpenArtist,
    required this.onPlay,
    required this.onShuffle,
    required this.onPlayTrack,
    required this.onTrackOptions,
    required this.onCredits,
    required this.onRetry,
    this.onOptions,
  });

  final VoidCallback onBack;

  /// "More options" in the top bar (WI-039): the album's options sheet.
  /// Null while the album is not loaded (no button).
  final VoidCallback? onOptions;

  /// The artist link under the title: the album's artist (S-22).
  final void Function(MediaId artistId) onOpenArtist;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  /// A tracklist row: plays the album from that track.
  final void Function(Track track) onPlayTrack;

  /// A row's "more" button (Studio): Track options (S-34) for that track.
  final void Function(Track track) onTrackOptions;

  /// Studio's "Credits and details": Track info (S-54) for [track], the
  /// album's first.
  final void Function(Track track) onCredits;

  /// "Try again" after the album failed to load.
  final VoidCallback onRetry;
}

/// The sizes one mode's Album uses (`gen/s_shared.js` `albumBody`: A / B).
final class AlbumLook {
  const AlbumLook({
    required this.sleeveSize,
    required this.recordSize,
    required this.recordStart,
    required this.titleTop,
    required this.buttonsTop,
    required this.buttonSize,
    required this.listGap,
    required this.rowDensity,
    required this.trailing,
    required this.dockClearance,
    this.rowHeight,
  });

  final double sleeveSize;
  final double recordSize;
  final double recordStart;

  /// Space between the sleeve and the title.
  final double titleTop;

  /// Space between the artist line and the buttons.
  final double buttonsTop;
  final OffbeatPillSize buttonSize;

  /// Space between the buttons and the tracklist.
  final double listGap;

  /// The tracklist's rows (a number lead, so only the height counts).
  final OffbeatRowDensity rowDensity;
  final OffbeatTrackTrailing trailing;

  /// The rows' height when it is not [rowDensity]'s.
  final double? rowHeight;

  /// Space between the content's end and the dock's margin (the
  /// artboard's bottom padding less the dock's 22 px margin).
  final double dockClearance;
}

/// Space under the title (`margin: … 0 8px`).
const double _titleBottom = 8;

/// The artist link's avatar (`face(…, 24)`).
const double _artistFace = 24;

/// The artist line's drawn height: the link's 44 px box less the design's
/// `margin: -6px 0` on each side. The link's target is 48, so it reaches 8
/// above and below this line, over the space around it.
const double _artistLineHeight = 44 - 2 * 6;
const double _artistTargetReach =
    (OffbeatPressable.minTarget - _artistLineHeight) / 2;

/// Space between the play and shuffle buttons (`gap: 10px`).
const double _buttonGap = 10;

/// The album's length as the artist line shows it: whole minutes, rounded
/// ("31 min"; at least "1 min" for anything shorter), hours from 60 minutes
/// on ("1 hr 12 min", "2 hr").
String albumLengthText(Duration length, AppLocalizations l10n) {
  var minutes = (length.inSeconds / 60).round();
  if (minutes == 0 && length > Duration.zero) minutes = 1;
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return l10n.albumLengthMinutes(minutes);
  if (rest == 0) return l10n.albumLengthHours(hours);
  return l10n.albumLengthHoursMinutes(hours, rest);
}

/// "2025, 8 songs, 31 min" (no year: "8 songs, 31 min"). The songs are the
/// ones in the library, not the album's tag total.
String albumDetailsText(AlbumContent content, AppLocalizations l10n) {
  final songs = content.tracks.length;
  final length = albumLengthText(content.length, l10n);
  final year = content.album.year;
  return year == null
      ? l10n.albumDetailsNoYear(songs, length)
      : l10n.albumDetails('$year', songs, length);
}

/// The Album and Artist screens' frame: the glow behind everything (the
/// playing track's, `OffbeatGlow`), the top bar under the status bar (back;
/// "More options" when [onOptions] is set, WI-039), [slivers], and
/// [dockClearance] of room for the dock at the end.
class CollectionScaffold extends StatelessWidget {
  const CollectionScaffold({
    super.key,
    required this.onBack,
    required this.dockClearance,
    required this.slivers,
    this.onOptions,
  });

  final VoidCallback onBack;

  /// The top bar's "More options" (`ellipsis`, `text-1`); none when null.
  final VoidCallback? onOptions;

  /// Space between the content's end and the dock's margin (the
  /// artboard's bottom padding less the dock's 22 px margin).
  final double dockClearance;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    return OffbeatGlow(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            sliver: SliverToBoxAdapter(
              child: OffbeatTopBar(
                onBack: onBack,
                trailing: onOptions == null
                    ? null
                    : OffbeatIconButton(
                        icon: OffbeatIcons.ellipsis,
                        semanticLabel: AppLocalizations.of(context)
                            .collectionMoreOptions,
                        color: ControlColors.of(context).tokens.text1,
                        onPressed: onOptions,
                      ),
              ),
            ),
          ),
          ...slivers,
          SliverToBoxAdapter(
            child: SizedBox(
              height: OffbeatDockGeometry.bottomOf(context) + dockClearance,
            ),
          ),
        ],
      ),
    );
  }
}

/// The album's head: sleeve over the record, title, artist line (artist
/// link, details, then [extras], e.g. Studio's quality badge), Play and
/// Shuffle.
class AlbumHeader extends StatelessWidget {
  const AlbumHeader({
    super.key,
    required this.content,
    required this.artwork,
    required this.look,
    required this.actions,
    this.extras = const [],
  });

  final AlbumContent content;
  final ImageProvider? artwork;
  final AlbumLook look;
  final AlbumActions actions;
  final List<Widget> extras;

  /// Colour of the details line ("2010, 10 songs, 26 min"): `text-3`, as
  /// drawn, on Ink; `text-2` on Bone, where the album's glow tints the page
  /// under it and `text-3` falls below 4.5:1 (4.44–4.47; WI-051 audit A2).
  /// `design-direction.md` §9 checks text over a glow only for `text-1`
  /// and `text-2`.
  static Color detailsColor(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return Theme.of(context).brightness == Brightness.light ? t.text2 : t.text3;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final album = content.album;
    final playable = content.tracks.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s8,
        OffbeatSpacing.screenMargin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OffbeatRecordSleeve(
            image: artwork,
            sleeveSize: look.sleeveSize,
            recordSize: look.recordSize,
            recordStart: look.recordStart,
            semanticLabel: l10n.albumCover(album.title),
          ),
          SizedBox(height: look.titleTop),
          Semantics(
            header: true,
            child: Text(
              album.title,
              style: OffbeatType.displayL.copyWith(color: t.text1),
            ),
          ),
          const SizedBox(height: _titleBottom - _artistTargetReach),
          Wrap(
            spacing: OffbeatSpacing.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // A blank artist tag gets no link (BUG-010 decides what such
              // albums show everywhere).
              if (album.artist.trim().isNotEmpty)
                AlbumArtistLink(
                  name: album.artist,
                  onPressed: () => actions.onOpenArtist(album.artistId),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: OffbeatPressable.minTarget,
                ),
                // As tall as the link's target, so the line keeps its
                // place without the link too.
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    albumDetailsText(content, l10n),
                    style: OffbeatType.label
                        .copyWith(
                          fontWeight: FontWeight.w400,
                          color: detailsColor(context),
                        )
                        .withTabularFigures(),
                  ),
                ),
              ),
              ...extras,
            ],
          ),
          SizedBox(height: look.buttonsTop - _artistTargetReach),
          Wrap(
            spacing: _buttonGap,
            runSpacing: _buttonGap,
            children: [
              OffbeatPillButton(
                label: l10n.albumPlay,
                icon: OffbeatIcons.play,
                iconFilled: true,
                variant: OffbeatPillVariant.primary,
                size: look.buttonSize,
                onPressed: playable ? actions.onPlay : null,
              ),
              OffbeatPillButton(
                label: l10n.albumShuffle,
                icon: OffbeatIcons.shuffle,
                size: look.buttonSize,
                onPressed: playable ? actions.onShuffle : null,
              ),
            ],
          ),
          SizedBox(height: look.listGap),
        ],
      ),
    );
  }
}

/// The artist link under an album's title: a 24 px face and the name in
/// label type, in a 48 px target (the design's 44, owner rule).
///
/// Local files carry no artist photos, so the face is the artist
/// placeholder.
class AlbumArtistLink extends StatelessWidget {
  const AlbumArtistLink({
    super.key,
    required this.name,
    required this.onPressed,
  });

  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? colors.pressedSurface
                : Colors.transparent,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OffbeatArtwork.artist(image: null, size: _artistFace),
              const SizedBox(width: OffbeatSpacing.s8),
              Flexible(
                child: Text(
                  name,
                  style: OffbeatType.label.copyWith(color: colors.tokens.text1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tracklist: numbered rows in album order, the current track in the
/// accent with moving bars (still while paused).
class AlbumTrackList extends StatelessWidget {
  const AlbumTrackList({
    super.key,
    required this.tracks,
    required this.look,
    required this.actions,
    this.currentTrackId,
    this.playing = false,
  });

  final List<Track> tracks;
  final AlbumLook look;
  final AlbumActions actions;
  final MediaId? currentTrackId;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: tracks.length,
      itemBuilder: (context, i) {
        final track = tracks[i];
        final more =
            look.trailing == OffbeatTrackTrailing.more ||
            look.trailing == OffbeatTrackTrailing.both;
        return OffbeatTrackRow(
          title: track.title,
          lead: OffbeatTrackLead.number,
          index: i + 1,
          duration: track.duration,
          trailing: look.trailing,
          current: track.id == currentTrackId,
          playing: playing,
          density: look.rowDensity,
          minHeight: look.rowHeight,
          onTap: () => actions.onPlayTrack(track),
          onMore: more ? () => actions.onTrackOptions(track) : null,
        );
      },
    );
  }
}

/// What the Album or Artist screen shows instead of its content: nothing
/// while it loads, the error block with "Try again" ([onRetry]) when it
/// failed, and [goneTitle] / [goneBody] when it is gone from the library.
List<Widget> collectionStatusSlivers<T>(
  BuildContext context,
  AsyncValue<T?> value, {
  required String goneTitle,
  required String goneBody,
  required VoidCallback onRetry,
}) {
  final l10n = AppLocalizations.of(context);
  if (value.hasValue && value.value == null) {
    return [
      SliverToBoxAdapter(
        child: OffbeatEmptyState.error(title: goneTitle, body: goneBody),
      ),
    ];
  }
  if (value.hasError && !value.hasValue) {
    return [
      SliverToBoxAdapter(
        child: OffbeatEmptyState.error(
          title: l10n.errorStateTitle,
          body: l10n.errorStateBody,
          actions: [
            OffbeatPillButton(label: l10n.errorStateRetry, onPressed: onRetry),
          ],
        ),
      ),
    ];
  }
  return const [];
}

/// [collectionStatusSlivers] for an album.
List<Widget> albumStatusSlivers(
  BuildContext context,
  AsyncValue<AlbumContent?> album,
  AlbumActions actions,
) {
  final l10n = AppLocalizations.of(context);
  return collectionStatusSlivers(
    context,
    album,
    goneTitle: l10n.albumGoneTitle,
    goneBody: l10n.albumGoneBody,
    onRetry: actions.onRetry,
  );
}
