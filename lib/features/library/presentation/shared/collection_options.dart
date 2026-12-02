import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/library_providers.dart';
import '../../domain/pin.dart';
import 'library_parts.dart';

// The options of a whole album or artist (WI-039, carried over from WI-034:
// the "More options" button that `A-S20` / `B-S20` / `A-S22` / `B-S22`
// draw in the top bar). Built from Track options' parts (WI-038): the same
// head and items, opened with `showLibrarySheet` above the shell. The
// album heart is left out in v1 (likes are per song; liking a whole album
// would change Liked songs in bulk), so there is no Like here either.

/// How the sheet names its pin.
enum CollectionPinStyle {
  /// "Pin" / "Unpin" (an album; an artist in Simple).
  pin,

  /// "Follow" / "Unfollow" (an artist in Studio, as its page's button).
  follow,
}

/// What the sheet's items do; the page fills it in. Each one closes the
/// sheet first except Add to playlist, which opens above it (as in Track
/// options).
final class CollectionOptionsActions {
  const CollectionOptionsActions({
    required this.close,
    required this.playNext,
    required this.addToQueue,
    required this.addToPlaylist,
    required this.togglePin,
    this.goToArtist,
  });

  final VoidCallback close;
  final VoidCallback playNext;
  final VoidCallback addToQueue;
  final VoidCallback addToPlaylist;
  final VoidCallback togglePin;

  /// An album's artist (S-22); null for an artist.
  final VoidCallback? goToArtist;
}

/// The sheet: the album or artist ([LibraryOptionsHeader]), then Play
/// next, Add to queue, Add to playlist (all its songs), Pin / Unpin (or
/// Follow / Unfollow) and, for an album, Go to artist. Without songs (a
/// rescan emptied it) only the pin and the artist link are offered.
class CollectionOptionsSheet extends ConsumerWidget {
  const CollectionOptionsSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.artwork,
    required this.pin,
    required this.actions,
    required this.hasSongs,
    this.pinStyle = CollectionPinStyle.pin,
  });

  final String title;
  final String subtitle;
  final ImageProvider? artwork;

  /// The album or artist as a pin; its state comes from `isPinnedProvider`.
  final PinTarget pin;
  final CollectionOptionsActions actions;
  final bool hasSongs;
  final CollectionPinStyle pinStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pinned = ref.watch(isPinnedProvider(pin)).value ?? false;
    final follow = pinStyle == CollectionPinStyle.follow;

    VoidCallback tapped(VoidCallback action) => () {
      unawaited(HapticFeedback.lightImpact());
      action();
    };

    return OffbeatSheet(
      semanticLabel: l10n.libraryOptions,
      header: LibraryOptionsHeader(
        title: title,
        subtitle: subtitle,
        artwork: artwork,
        round: pin is ArtistPin,
        onClose: actions.close,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasSongs) ...[
            LibrarySheetItem(
              label: l10n.trackOptionsPlayNext,
              icon: OffbeatIcons.listStart,
              onPressed: tapped(actions.playNext),
            ),
            LibrarySheetItem(
              label: l10n.trackOptionsAddToQueue,
              icon: OffbeatIcons.listPlus,
              onPressed: tapped(actions.addToQueue),
            ),
            LibrarySheetItem(
              label: l10n.addToPlaylistTitle,
              icon: OffbeatIcons.circlePlus,
              onPressed: actions.addToPlaylist,
            ),
          ],
          LibrarySheetItem(
            label: follow
                ? (pinned ? l10n.collectionUnfollow : l10n.artistFollow)
                : (pinned ? l10n.libraryUnpin : l10n.libraryPin),
            icon: follow
                ? (pinned ? OffbeatIcons.check : OffbeatIcons.plus)
                : OffbeatIcons.pin,
            onPressed: tapped(actions.togglePin),
          ),
          if (actions.goToArtist != null)
            LibrarySheetItem(
              label: l10n.trackOptionsGoToArtist,
              icon: OffbeatIcons.user,
              onPressed: actions.goToArtist!,
            ),
        ],
      ),
    );
  }
}
