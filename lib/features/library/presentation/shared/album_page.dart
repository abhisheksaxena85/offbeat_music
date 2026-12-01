import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../player/data/playback_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import '../simple/simple_album_view.dart';
import '../studio/studio_album_view.dart';
import 'album_controller.dart';
import 'album_parts.dart';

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

    final actions = AlbumActions(
      onBack: () => context.pop(),
      onOpenArtist: (artistId) => context.push(
        ShellScreens.artist.locationUnder(base, {'artistId': artistId.value}),
      ),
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
    final artwork = id == null || files == null
        ? null
        : FileImage(files(id, large: true));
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
