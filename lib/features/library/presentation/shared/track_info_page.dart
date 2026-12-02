import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../history/data/history_providers.dart';
import '../../../home/presentation/shared/home_sections_controller.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../studio/studio_track_info_view.dart';
import 'track_info_controller.dart';
import 'song_artwork.dart';

// Track info's wiring (S-54, Studio only; WI-046): what it reads, where
// taps go. `studio/studio_track_info_view.dart` draws it.

/// Track info (S-54) of the song [trackId], above the shell. Opened from
/// Track options' "Track info" (S-34), Studio Album's "Credits and details"
/// (the album's first song) and Now Playing's quality chip; always as
/// `…/track/:trackId/info`, so Back returns to what is below it.
/// [openTagEditor] opens the tag editor (S-53) for the same song.
class TrackInfoPage extends ConsumerWidget {
  const TrackInfoPage({super.key, required this.trackId, this.openTagEditor});

  final String trackId;
  final VoidCallback? openTagEditor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final id = MediaId.tryParse(trackId);
    final track = ref.watch(trackInfoTrackProvider(trackId));
    final plays = id == null ? 0 : ref.watch(playCountProvider(id)).value ?? 0;
    final lastPlayed = id == null
        ? null
        : ref.watch(lastPlayedProvider(id)).value;
    final today = ref.watch(homeDayProvider);
    final files = ref.watch(albumArtworkFilesProvider);
    final song = track.value;

    // Above the shell, so the shell's status-bar style does not reach it:
    // dark icons on Bone, light on Ink (WI-051, audit A5).
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: StudioTrackInfoView(
        info: track.whenData(
          (track) => track == null
              ? null
              : TrackInfoViewData.of(
                  track,
                  plays: plays,
                  lastPlayed: lastPlayed,
                  today: today,
                  l10n: l10n,
                ),
        ),
        artwork: song == null
            ? null
            : songArtwork(
                song,
                (album) => files == null ? null : FileImage(files(album)),
              ),
        actions: TrackInfoActions(
          onBack: () => context.pop(),
          onEditTags: song == null ? null : openTagEditor,
          onRetry: () => ref.invalidate(trackInfoTrackProvider(trackId)),
        ),
      ),
    );
  }
}
