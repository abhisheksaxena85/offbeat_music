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
import '../../domain/track.dart';
import '../simple/simple_album_view.dart';
import '../studio/studio_album_view.dart';
import 'add_to_playlist.dart';
import 'album_controller.dart';
import 'album_parts.dart';
import 'collection_options.dart';
import 'library_parts.dart';
import 'display_names.dart';

// The Album's wiring, once for both modes (ADR-001; WI-034): what it
// reads, where taps go. Each mode's layout draws it: `simple/` and
// `studio/`.

/// Album (S-20): the album [albumId] (a `MediaId` as the route carries it;
/// one that does not parse reads as a gone album), opened below the tab at
/// [base] (`/s/library`), where the screens it opens go too.
class AlbumPage extends ConsumerWidget {
  const AlbumPage({
    super.key,
    required this.mode,
    required this.albumId,
    required this.base,
  });

  final AppMode mode;
  final String albumId;
  final String base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = MediaId.tryParse(albumId);
    final AsyncValue<AlbumContent?> album = id == null
        ? const AsyncData(null)
        : ref.watch(albumControllerProvider(id));
    final controller = id == null
        ? null
        : ref.read(albumControllerProvider(id).notifier);
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));

    String trackOptions(Track track) => ShellScreens.trackOptions.locationUnder(
      base,
      {'trackId': track.id.value},
    );
    final artwork = id == null || files == null
        ? null
        : FileImage(files(id, large: true));

    void openArtist(MediaId artistId) => unawaited(
      context.push(
        ShellScreens.artist.locationUnder(base, {'artistId': artistId.value}),
      ),
    );

    final content = album.value;
    final actions = AlbumActions(
      onBack: () => context.pop(),
      onOptions: content == null || controller == null
          ? null
          : () => unawaited(
              openAlbumOptions(
                context,
                content: content,
                artwork: artwork,
                controller: controller,
                onOpenArtist: openArtist,
              ),
            ),
      onOpenArtist: openArtist,
      onPlay: () => unawaited(controller?.play()),
      onShuffle: () => unawaited(controller?.shuffle()),
      onPlayTrack: (track) => unawaited(controller?.playTrack(track)),
      onTrackOptions: (track) => context.push(trackOptions(track)),
      onCredits: (track) => context.push(
        ShellScreens.trackInfo.locationUnder(trackOptions(track)),
      ),
      onRetry: () {
        if (id == null) return;
        // The queries behind the album too: a failed one stays failed until
        // it is read again.
        ref
          ..invalidate(albumProvider(id))
          ..invalidate(albumTracksProvider(id))
          ..invalidate(albumControllerProvider(id));
      },
    );
    final currentId = current == null ? null : MediaId.tryParse(current);
    return switch (mode) {
      AppMode.simple => SimpleAlbumView(
        album: album,
        artwork: artwork,
        actions: actions,
        currentTrackId: currentId,
        playing: playing,
      ),
      AppMode.studio => StudioAlbumView(
        album: album,
        artwork: artwork,
        actions: actions,
        currentTrackId: currentId,
        playing: playing,
      ),
    };
  }
}

/// The album's "More options" (WI-039): its options sheet above the shell.
/// Play next and Add to queue act on every song and are read out; Add to
/// playlist opens above the sheet; Pin / Unpin is read out; Go to artist
/// closes the sheet and opens the artist below the same tab.
Future<void> openAlbumOptions(
  BuildContext context, {
  required AlbumContent content,
  required ImageProvider? artwork,
  required AlbumController controller,
  required void Function(MediaId artistId) onOpenArtist,
}) {
  final l10n = AppLocalizations.of(context);
  final album = content.album;
  return showLibrarySheet(context, (sheet) {
    void close() => Navigator.of(sheet).pop();
    return CollectionOptionsSheet(
      title: album.title,
      subtitle: l10n.libraryAlbumBy(displayArtist(album.artist, l10n)),
      artwork: artwork,
      pin: AlbumPin(album.id),
      hasSongs: content.tracks.isNotEmpty,
      actions: CollectionOptionsActions(
        close: close,
        playNext: () {
          unawaited(controller.playNext());
          announceLibrary(context, l10n.trackOptionsPlayingNext(album.title));
          close();
        },
        addToQueue: () {
          unawaited(controller.addToQueue());
          announceLibrary(context, l10n.trackOptionsAddedToQueue(album.title));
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
          final pinned = await controller.togglePin();
          if (!context.mounted) return;
          announceLibrary(
            context,
            pinned
                ? l10n.libraryPinnedAnnouncement(album.title)
                : l10n.libraryUnpinnedAnnouncement(album.title),
          );
        },
        goToArtist: () {
          close();
          onOpenArtist(album.artistId);
        },
      ),
    );
  });
}
