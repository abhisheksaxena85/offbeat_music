import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../player/data/playback_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../../domain/pin.dart';
import '../simple/simple_artist_view.dart';
import '../studio/studio_artist_view.dart';
import 'add_to_playlist.dart';
import 'artist_controller.dart';
import 'artist_parts.dart';
import 'collection_options.dart';
import 'library_parts.dart';
import 'display_names.dart';

// The Artist's wiring, once for both modes (ADR-001; WI-034): what it
// reads, where taps go. Each mode's layout draws it: `simple/` and
// `studio/`.

/// Artist (S-22): the artist [artistId] (a `MediaId` as the route carries
/// it; one that does not parse reads as a gone artist), opened below the
/// tab at [base] (`/s/library`), where the screens it opens go too.
class ArtistPage extends ConsumerWidget {
  const ArtistPage({
    super.key,
    required this.mode,
    required this.artistId,
    required this.base,
  });

  final AppMode mode;
  final String artistId;
  final String base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = MediaId.tryParse(artistId);
    final AsyncValue<ArtistContent?> artist = id == null
        ? const AsyncData(null)
        : ref.watch(artistControllerProvider(id));
    final controller = id == null
        ? null
        : ref.read(artistControllerProvider(id).notifier);
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));
    final l10n = AppLocalizations.of(context);

    ImageProvider? artworkOf(MediaId albumId, {bool large = false}) =>
        files == null ? null : FileImage(files(albumId, large: large));

    Future<void> toggleFollow() async {
      final stored = artist.value?.artist.name;
      final name = stored == null ? null : displayArtist(stored, l10n);
      final following = await controller?.toggleFollow();
      if (following == null || name == null || !context.mounted) return;
      announceLibrary(
        context,
        following
            ? l10n.artistFollowedAnnouncement(name)
            : l10n.artistUnfollowedAnnouncement(name),
      );
    }

    final content = artist.value;
    final actions = ArtistActions(
      onBack: () => context.pop(),
      onOptions: content == null || controller == null
          ? null
          : () => unawaited(
              openArtistOptions(
                context,
                mode: mode,
                content: content,
                controller: controller,
                artworkOf: artworkOf,
              ),
            ),
      onPlay: () => unawaited(controller?.play()),
      onShuffle: () => unawaited(controller?.shuffle()),
      onPlayPopular: (track) => unawaited(controller?.playPopular(track)),
      onTrackOptions: (track) => context.push(
        ShellScreens.trackOptions.locationUnder(base, {
          'trackId': track.id.value,
        }),
      ),
      onOpenAlbum: (albumId) => context.push(
        ShellScreens.album.locationUnder(base, {'albumId': albumId.value}),
      ),
      onOpenArtist: (artistId) => context.push(
        ShellScreens.artist.locationUnder(base, {'artistId': artistId.value}),
      ),
      onToggleFollow: () => unawaited(toggleFollow()),
      onRetry: () {
        if (id == null) return;
        // The queries behind the artist too: a failed one stays failed
        // until it is read again.
        ref
          ..invalidate(artistProvider(id))
          ..invalidate(artistTracksProvider(id))
          ..invalidate(artistPopularTracksProvider(id))
          ..invalidate(artistAlbumsProvider(id))
          ..invalidate(artistControllerProvider(id));
      },
    );
    final currentId = current == null ? null : MediaId.tryParse(current);
    return switch (mode) {
      AppMode.simple => SimpleArtistView(
        artist: artist,
        artworkOf: artworkOf,
        actions: actions,
        currentTrackId: currentId,
        playing: playing,
      ),
      AppMode.studio => StudioArtistView(
        artist: artist,
        artworkOf: artworkOf,
        actions: actions,
        following:
            id != null &&
            (ref.watch(isPinnedProvider(ArtistPin(id))).value ?? false),
        similar: id == null
            ? const []
            : ref.watch(similarArtistsOfProvider(id)).value ?? const [],
        currentTrackId: currentId,
        playing: playing,
      ),
    };
  }
}

/// The artist's "More options" (WI-039): its options sheet above the
/// shell. Play next and Add to queue act on every song by the artist and
/// are read out; Add to playlist opens above the sheet; Pin / Unpin (Studio:
/// Follow / Unfollow, as the page's button) is read out.
Future<void> openArtistOptions(
  BuildContext context, {
  required AppMode mode,
  required ArtistContent content,
  required ArtistController controller,
  required LibraryArtworkOf artworkOf,
}) {
  final l10n = AppLocalizations.of(context);
  final artist = content.artist;
  final name = displayArtist(artist.name, l10n);
  final sleeves = artistSleeves(content.albums, artworkOf);
  final follow = mode == AppMode.studio;
  return showLibrarySheet(context, (sheet) {
    void close() => Navigator.of(sheet).pop();
    return CollectionOptionsSheet(
      title: name,
      subtitle: l10n.libraryArtistSongs(content.tracks.length),
      artwork: sleeves.isEmpty ? null : sleeves.first,
      pin: ArtistPin(artist.id),
      pinStyle: follow ? CollectionPinStyle.follow : CollectionPinStyle.pin,
      hasSongs: content.tracks.isNotEmpty,
      actions: CollectionOptionsActions(
        close: close,
        playNext: () {
          unawaited(controller.playNext());
          announceLibrary(context, l10n.trackOptionsPlayingNext(name));
          close();
        },
        addToQueue: () {
          unawaited(controller.addToQueue());
          announceLibrary(context, l10n.trackOptionsAddedToQueue(name));
          close();
        },
        addToPlaylist: () => unawaited(
          showLibrarySheet(
            sheet,
            (_) => AddToPlaylistSheet.songs(
              ids: [for (final track in content.tracks) track.id],
            ),
          ),
        ),
        togglePin: () async {
          close();
          final pinned = await controller.toggleFollow();
          if (!context.mounted) return;
          announceLibrary(
            context,
            follow
                ? (pinned
                      ? l10n.artistFollowedAnnouncement(name)
                      : l10n.artistUnfollowedAnnouncement(name))
                : (pinned
                      ? l10n.libraryPinnedAnnouncement(name)
                      : l10n.libraryUnpinnedAnnouncement(name)),
          );
        },
      ),
    );
  });
}
