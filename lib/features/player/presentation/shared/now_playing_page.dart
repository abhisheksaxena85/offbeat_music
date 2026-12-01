import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../settings/domain/settings_values.dart';
import '../simple/simple_now_playing_view.dart';
import '../studio/studio_now_playing_view.dart';
import 'now_playing_controller.dart';
import 'now_playing_parts.dart';

/// Where Now Playing's links go; the page fills it once for both layouts.
final class NowPlayingNavigation {
  const NowPlayingNavigation({
    required this.close,
    this.openAlbum,
    this.openArtist,
    this.moreOptions,
    this.openUpNext,
    this.openLyrics,
    this.openTrackInfo,
    this.openOutput,
    this.openSleepTimer,
    this.openEqualizer,
  });

  final VoidCallback close;

  /// Null while the track's album / artist is not known (not a library
  /// track, or still being read).
  final VoidCallback? openAlbum;
  final VoidCallback? openArtist;
  final VoidCallback? moreOptions;

  /// S-32 Up Next (with Lyrics as its other tab; WI-037).
  final VoidCallback? openUpNext;

  /// S-33 Lyrics (WI-037).
  final VoidCallback? openLyrics;

  /// Studio: S-54 Track info (WI-046), S-37 Output (WI-044), S-36 Sleep
  /// timer (WI-038), S-50 Equalizer (WI-041; below the tab, closing the
  /// player).
  final VoidCallback? openTrackInfo;
  final VoidCallback? openOutput;
  final VoidCallback? openSleepTimer;
  final VoidCallback? openEqualizer;
}

/// S-30 Now Playing (WI-036): one route above the shell, one controller set
/// (`now_playing_controller.dart`), and the mode's layout
/// ([SimpleNowPlayingView], [StudioNowPlayingView]).
///
/// [base] is where it was opened (the tab, e.g. `/s/home`): the album and
/// the artist open there (closing the player), More options opens above it.
class NowPlayingPage extends ConsumerWidget {
  const NowPlayingPage({super.key, required this.mode, required this.base});

  final AppMode mode;
  final String base;

  String get _location => ShellScreens.nowPlaying.locationUnder(base);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(nowPlayingTrackProvider);
    final library = ref.watch(nowPlayingLibraryTrackProvider).value;
    void close() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(base);
      }
    }

    final albumId = library?.albumId.value;
    final artistId = library?.artistId.value;
    final trackId = track?.trackId?.value;
    final navigation = NowPlayingNavigation(
      close: close,
      openAlbum: albumId == null
          ? null
          : () => context.go(
              ShellScreens.album.locationUnder(base, {'albumId': albumId}),
            ),
      openArtist: artistId == null
          ? null
          : () => context.go(
              ShellScreens.artist.locationUnder(base, {'artistId': artistId}),
            ),
      moreOptions: trackId == null
          ? null
          : () => context.push(
              ShellScreens.trackOptions.locationUnder(_location, {
                'trackId': trackId,
              }),
            ),
      openUpNext: () =>
          context.push(ShellScreens.upNext.locationUnder(_location)),
      openLyrics: () =>
          context.push(ShellScreens.lyrics.locationUnder(_location)),
      openTrackInfo: trackId == null || mode != AppMode.studio
          ? null
          : () => context.push(
              ShellScreens.trackInfo.locationUnder(
                ShellScreens.trackOptions.locationUnder(_location, {
                  'trackId': trackId,
                }),
              ),
            ),
      openOutput: mode != AppMode.studio
          ? null
          : () => context.push(
              ShellScreens.outputDevice.locationUnder(_location),
            ),
      openSleepTimer: () =>
          context.push(ShellScreens.sleepTimer.locationUnder(_location)),
      openEqualizer: mode != AppMode.studio
          ? null
          : () => context.go(ShellScreens.equalizer.locationUnder(base)),
    );
    return NowPlayingFrame(
      child: track == null
          ? NowPlayingNothing(onClose: close)
          : switch (mode) {
              AppMode.simple => SimpleNowPlayingView(
                track: track,
                navigation: navigation,
              ),
              AppMode.studio => StudioNowPlayingView(
                track: track,
                navigation: navigation,
              ),
            },
    );
  }
}
