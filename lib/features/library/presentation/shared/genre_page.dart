import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../../design/accent/accent_palette.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/motion.dart';
import '../../../player/data/playback_providers.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../studio/studio_genre_view.dart';
import 'genre_controller.dart';

// Genre's wiring (S-23, Studio only; WI-045): what it reads, where taps go.
// `studio/studio_genre_view.dart` draws it.

/// Genre and mood (S-23): the genre tag or mood [genreId] as the route
/// carries it ([genreSubjectOf]), opened below the tab at [base]
/// (`/x/search`), where the screens it opens go too. Studio Search's browse
/// tiles open a genre; Studio Home's mood chips open a mood.
class GenrePage extends ConsumerWidget {
  const GenrePage({super.key, required this.genreId, required this.base});

  final String genreId;
  final String base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final genre = ref.watch(genreControllerProvider(genreId));
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));
    final albums = genre.value?.albums ?? const [];
    final glow = albums.isEmpty
        ? null
        : ref.watch(genreGlowProvider(albums.first.id)).value;

    ImageProvider? artworkOf(MediaId albumId, {bool large = false}) =>
        files == null ? null : FileImage(files(albumId, large: large));

    void open(ShellScreen screen, Map<String, String> params) =>
        unawaited(context.push(screen.locationUnder(base, params)));

    final actions = GenreActions(
      onBack: () => context.pop(),
      onPlayPopular: (track) => unawaited(
        ref.read(genreControllerProvider(genreId).notifier).playPopular(track),
      ),
      onTrackOptions: (track) =>
          open(ShellScreens.trackOptions, {'trackId': track.id.value}),
      onOpenAlbum: (albumId) =>
          open(ShellScreens.album, {'albumId': albumId.value}),
      onOpenArtist: (artistId) =>
          open(ShellScreens.artist, {'artistId': artistId.value}),
      onRetry: () => ref
        ..invalidate(libraryGenresProvider)
        ..invalidate(genreControllerProvider(genreId)),
    );
    final theme = Theme.of(context);
    return AnimatedTheme(
      data: glow == null ? theme : themeWithGenreGlow(theme, glow),
      duration: OffbeatDockMotion.reduceMotionOf(context)
          ? OffbeatMotion.micro
          : OffbeatMotion.colour,
      child: StudioGenreView(
        genre: genre,
        artworkOf: artworkOf,
        actions: actions,
        currentTrackId: current == null ? null : MediaId.tryParse(current),
        playing: playing,
      ),
    );
  }
}

/// [theme] with its glow taken from [palette] (the genre's colour), as
/// `themeWithAccent` sets it for the playing track: the palette's glow in
/// dark, its accent at the light glow's alpha in light. The accent itself
/// stays the playing track's (`design-direction.md` §2.2).
ThemeData themeWithGenreGlow(ThemeData theme, AccentPalette palette) {
  final colors = theme.extension<OffbeatColors>();
  if (colors == null) return theme;
  final dark = theme.brightness == Brightness.dark;
  return theme.copyWith(
    extensions: {
      ...theme.extensions,
      colors.type: colors.copyWith(
        glow: dark
            ? palette.glow
            : palette.accentDark.withValues(alpha: OffbeatColors.light.glow.a),
      ),
    }.values,
  );
}
