import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../player/data/queue_controls.dart';
import '../../../player/data/queue_providers.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import 'library_parts.dart';
import 'song_artwork.dart';
import 'display_names.dart';

part 'track_options.g.dart';

// Track options (S-34; WI-038), one sheet for both modes: `A-S34` and
// `B-S34` draw the same sheet, Studio adds Download (hidden, ADR-008),
// Track info and Edit tags (placeholders until WI-046). Opened as
// `…/track/:trackId` below a tab or below Now Playing.

/// The song the sheet acts on, read from the library; null when [trackId]
/// is not a library song (any more).
@riverpod
Future<Track?> trackOptionsTrack(Ref ref, String trackId) async {
  final id = MediaId.tryParse(trackId);
  if (id == null) return null;
  return ref.watch(trackRepositoryProvider).byId(id);
}

/// Hands [text] to the system's share sheet.
typedef TextSharer = Future<void> Function(String text);

/// The system share sheet (share_plus); tests replace it.
@riverpod
TextSharer textSharer(Ref ref) =>
    (text) => SharePlus.instance.share(ShareParams(text: text));

/// What the sheet's options do to a song.
final class TrackOptionsActions {
  const TrackOptionsActions({
    required this.likes,
    required this.queue,
    required this.shareText,
  });

  final LikeControls likes;
  final QueueControls queue;
  final TextSharer shareText;

  /// Likes or unlikes [track]; returns whether it is liked now.
  Future<bool> toggleLike(Track track) => likes.toggle(track.id);

  /// Puts [track] right after the current song (starts it when nothing is
  /// queued).
  Future<void> playNext(Track track) => queue.playNext([track]);

  /// Puts [track] at the end of the queue.
  Future<void> addToQueue(Track track) => queue.addToQueue([track]);

  /// Shares [text] ("Title — Artist").
  Future<void> share(String text) => shareText(text);
}

@riverpod
TrackOptionsActions trackOptionsActions(Ref ref) => TrackOptionsActions(
  likes: ref.watch(likeControlsProvider),
  queue: ref.watch(queueControlsProvider),
  shareText: ref.watch(textSharerProvider),
);

/// Where the sheet's links go; the route fills it in. Null hides an item
/// (Track info and Edit tags in Simple).
final class TrackOptionsNavigation {
  const TrackOptionsNavigation({
    required this.close,
    required this.addToPlaylist,
    required this.openAlbum,
    required this.openArtist,
    required this.openSleepTimer,
    this.openTrackInfo,
    this.openTagEditor,
  });

  final VoidCallback close;

  /// S-35, above this sheet (WI-035).
  final VoidCallback addToPlaylist;
  final ValueChanged<MediaId> openAlbum;
  final ValueChanged<MediaId> openArtist;

  /// S-36 in this sheet's place.
  final VoidCallback openSleepTimer;

  /// Studio: S-54 Track info and S-53 Tag editor (WI-046).
  final VoidCallback? openTrackInfo;
  final VoidCallback? openTagEditor;
}

/// The page that shows [TrackOptionsSheet] as a modal sheet above
/// everything (the route sits on the root navigator), on the theme's scrim;
/// dragged down or the scrim tapped, it goes back. No slide with reduce
/// motion.
class TrackOptionsSheetPage extends Page<void> {
  const TrackOptionsSheetPage({
    super.key,
    required this.mode,
    required this.trackId,
    required this.navigation,
  });

  final AppMode mode;
  final String trackId;
  final TrackOptionsNavigation navigation;

  @override
  Route<void> createRoute(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ModalBottomSheetRoute<void>(
      settings: this,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: c.scrim,
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => TrackOptionsSheet(
        mode: mode,
        trackId: trackId,
        navigation: navigation,
      ),
    );
  }
}

/// The sheet (`A-S34-TrackOptions`, `B-S34-TrackOptions`): the song (48 px
/// sleeve, title, artist, Close); Like, Add to playlist and Share as three
/// tiles; then Play next, Add to queue, Go to album, Go to artist, Sleep
/// timer and, in Studio, Track info and Edit tags. Download is hidden
/// (ADR-008). Like is drawn in the accent once the song is liked (the
/// liked heart, design-direction.md §2.2).
class TrackOptionsSheet extends ConsumerWidget {
  const TrackOptionsSheet({
    super.key,
    required this.mode,
    required this.trackId,
    required this.navigation,
  });

  final AppMode mode;
  final String trackId;
  final TrackOptionsNavigation navigation;

  static const double sleeveSize = 48;

  /// The most the sheet takes of the screen's height.
  static const double maxHeightShare = 0.9;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final found = ref.watch(trackOptionsTrackProvider(trackId));
    final track = found.value;
    // Read when an option is tapped (it reaches the database and the
    // player), not to draw the sheet.
    TrackOptionsActions actions() => ref.read(trackOptionsActionsProvider);
    final liked =
        track != null && (ref.watch(isLikedProvider(track.id)).value ?? false);
    final files = ref.watch(albumArtworkFilesProvider);

    void announce(String message) => SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );

    /// Runs [action] on the song, closes the sheet and reads [done] out.
    void act(Future<void> Function(Track track) action, String done) {
      if (track == null) return;
      unawaited(HapticFeedback.lightImpact());
      unawaited(action(track));
      announce(done);
      navigation.close();
    }

    Future<void> toggleLike() async {
      if (track == null) return;
      unawaited(HapticFeedback.lightImpact());
      final now = await actions().toggleLike(track);
      if (!context.mounted) return;
      announce(
        now
            ? l10n.addToPlaylistAddedTo(l10n.likedSongs)
            : l10n.addToPlaylistTakenOut(l10n.likedSongs),
      );
    }

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        6 - OffbeatListRow.targetInset,
        OffbeatSpacing.s12 - OffbeatListRow.targetInset,
        14 - OffbeatListRow.targetInset,
      ),
      child: Row(
        children: [
          OffbeatArtwork(
            image: track == null
                ? null
                : songArtwork(
                    track,
                    (album) => files == null ? null : FileImage(files(album)),
                  ),
            size: sleeveSize,
          ),
          const SizedBox(width: OffbeatSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track?.title ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.bodyL.copyWith(color: c.text1),
                ),
                const SizedBox(height: 1),
                Text(
                  track == null ? '' : displayArtist(track.artist, l10n),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: c.text2,
                  ),
                ),
              ],
            ),
          ),
          OffbeatIconButton(
            icon: OffbeatIcons.x,
            semanticLabel: l10n.libraryClose,
            iconSize: 20,
            color: c.text2,
            onPressed: navigation.close,
          ),
        ],
      ),
    );

    final Widget body;
    if (found.hasValue && track == null) {
      body = OffbeatEmptyState.error(title: l10n.trackOptionsGone);
    } else if (track == null) {
      body = const SizedBox(height: OffbeatSpacing.s56);
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              0,
              OffbeatSpacing.screenMargin,
              10,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: TrackOptionsTile(
                      icon: OffbeatIcons.heart,
                      label: liked
                          ? l10n.trackOptionsLiked
                          : l10n.trackOptionsLike,
                      selected: liked,
                      onPressed: () => unawaited(toggleLike()),
                    ),
                  ),
                  const SizedBox(width: OffbeatSpacing.s8),
                  Expanded(
                    child: TrackOptionsTile(
                      icon: OffbeatIcons.circlePlus,
                      label: l10n.addToPlaylistTitle,
                      onPressed: navigation.addToPlaylist,
                    ),
                  ),
                  const SizedBox(width: OffbeatSpacing.s8),
                  Expanded(
                    child: TrackOptionsTile(
                      icon: OffbeatIcons.share2,
                      label: l10n.trackOptionsShare,
                      onPressed: () => unawaited(
                        actions().share(
                          l10n.trackOptionsShareText(
                            track.title,
                            displayArtist(track.artist, l10n),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          LibrarySheetItem(
            label: l10n.trackOptionsPlayNext,
            icon: OffbeatIcons.listStart,
            onPressed: () => act(
              (track) => actions().playNext(track),
              l10n.trackOptionsPlayingNext(track.title),
            ),
          ),
          LibrarySheetItem(
            label: l10n.trackOptionsAddToQueue,
            icon: OffbeatIcons.listPlus,
            onPressed: () => act(
              (track) => actions().addToQueue(track),
              l10n.trackOptionsAddedToQueue(track.title),
            ),
          ),
          LibrarySheetItem(
            label: l10n.trackOptionsGoToAlbum,
            icon: OffbeatIcons.disc3,
            onPressed: () => navigation.openAlbum(track.albumId),
          ),
          LibrarySheetItem(
            label: l10n.trackOptionsGoToArtist,
            icon: OffbeatIcons.user,
            onPressed: () => navigation.openArtist(track.artistId),
          ),
          LibrarySheetItem(
            label: l10n.upNextSleepTimer,
            icon: OffbeatIcons.moon,
            onPressed: navigation.openSleepTimer,
          ),
          // Download (`circle-arrow-down`) is hidden in v1 (ADR-008).
          if (mode == AppMode.studio && navigation.openTrackInfo != null)
            LibrarySheetItem(
              label: l10n.trackOptionsTrackInfo,
              icon: OffbeatIcons.info,
              onPressed: navigation.openTrackInfo!,
            ),
          if (mode == AppMode.studio && navigation.openTagEditor != null)
            LibrarySheetItem(
              label: l10n.trackOptionsEditTags,
              icon: OffbeatIcons.tag,
              onPressed: navigation.openTagEditor!,
            ),
        ],
      );
    }

    final screen = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screen * maxHeightShare),
      child: OffbeatSheet(
        semanticLabel: l10n.trackOptionsTitle,
        bottomPadding: math.max(30, MediaQuery.viewPaddingOf(context).bottom),
        header: header,
        child: body,
      ),
    );
  }
}

/// A quick tile of the sheet (`flex: 1; height: 76px; border-radius: 14px;
/// background: surface-3`): a 22 px icon over its label (label type,
/// `text-1`), 6 apart. With [selected] (Like on a liked song) the heart is
/// filled in the accent. Grows with large text instead of clipping.
class TrackOptionsTile extends StatelessWidget {
  const TrackOptionsTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// For a toggle (Like); null for an action.
  final bool? selected;

  static const double minHeight = 76;
  static const double iconSize = 22;
  static const double gap = 6;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final on = selected ?? false;
    return OffbeatPressable(
      onPressed: onPressed,
      selected: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (context, states) => AnimatedContainer(
        duration: OffbeatMotion.micro,
        constraints: const BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: OffbeatSpacing.s4,
          vertical: OffbeatSpacing.s8,
        ),
        decoration: BoxDecoration(
          color: states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : t.surface3,
          borderRadius: BorderRadius.circular(OffbeatRadii.card),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OffbeatIcon(
              icon,
              size: iconSize,
              filled: on,
              color: on ? colors.accent : t.text1,
            ),
            const SizedBox(height: gap),
            Text(
              label,
              textAlign: TextAlign.center,
              style: OffbeatType.label.copyWith(color: t.text1),
            ),
          ],
        ),
      ),
    );
  }
}
