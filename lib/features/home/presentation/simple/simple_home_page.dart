import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/first_run/sample_sleeves.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../app/routes/route_table.dart';
import '../../../../app/shells/simple/simple_dock.dart';
import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/card.dart';
import '../../../../design/components/music/shelf.dart';
import '../../../../design/components/music/tile.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/album.dart';
import '../../../library/domain/media_id.dart';
import '../../../library/domain/track.dart';
import '../../../player/data/playback_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../shared/home_content.dart';
import '../shared/home_controller.dart';

/// Simple's Home (S-10 `A-S10-Home`; S-76 `A-S76a-LightHome` in the light
/// theme), WI-030: the greeting with Settings, "Jump back in" as a 2 × 3
/// grid of tiles, the "Recently added" shelf of albums and the "Recently
/// played" tracks, from [homeControllerProvider]. An empty library shows
/// the S-72 block under the greeting instead.
///
/// Tiles and cards open the album (S-20) or "Liked songs" (S-21,
/// [ShellScreens.likedSongsId]); a track row plays the list from that track;
/// its "more" button opens Track options (S-34).
class SimpleHomePage extends ConsumerWidget {
  const SimpleHomePage({super.key});

  /// Where Simple's Home is; the screens it opens go below it.
  static final String location = AppRoutes.home(AppMode.simple);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final greeting = ref.watch(homeGreetingProvider);
    final home = ref.watch(homeControllerProvider);
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));

    void open(String location) => context.push(location);

    return SimpleHomeView(
      greeting: greeting,
      content: home.value,
      failed: home.hasError && !home.hasValue,
      artworkOf: files == null
          ? _noArtwork
          : (albumId, {large = false}) =>
                FileImage(files(albumId, large: large)),
      currentTrackId: current == null ? null : MediaId.tryParse(current),
      playing: playing,
      onSettings: () =>
          open(ShellScreens.settings.locationUnder(SimpleHomePage.location)),
      onOpenAlbum: (album) => open(
        ShellScreens.album.locationUnder(SimpleHomePage.location, {
          'albumId': album.id.value,
        }),
      ),
      onOpenLikedSongs: () => open(
        ShellScreens.playlist.locationUnder(SimpleHomePage.location, {
          'playlistId': ShellScreens.likedSongsId,
        }),
      ),
      onPlayTrack: (track) =>
          ref.read(homeControllerProvider.notifier).playRecentlyPlayed(track),
      onTrackOptions: (track) => open(
        ShellScreens.trackOptions.locationUnder(SimpleHomePage.location, {
          'trackId': track.id.value,
        }),
      ),
      onFindMusic: () =>
          context.go(AppRoutes.tab(AppMode.simple, ShellTab.search)),
      onScan: () => open(AppRoutes.musicAccess),
      onRetry: () => ref.invalidate(homeControllerProvider),
    );
  }

  static ImageProvider? _noArtwork(MediaId albumId, {bool large = false}) =>
      null;
}

/// An album's sleeve for Home: small for tiles and rows, large for cards.
typedef HomeArtworkOf = ImageProvider? Function(MediaId albumId, {bool large});

/// The layout of [SimpleHomePage], given its content (tests and the
/// comparison screenshots build it with fictional data).
class SimpleHomeView extends StatelessWidget {
  const SimpleHomeView({
    super.key,
    required this.greeting,
    required this.content,
    required this.artworkOf,
    required this.onSettings,
    required this.onOpenAlbum,
    required this.onOpenLikedSongs,
    required this.onPlayTrack,
    required this.onTrackOptions,
    required this.onFindMusic,
    required this.onScan,
    required this.onRetry,
    this.failed = false,
    this.currentTrackId,
    this.playing = false,
    this.likedSongsArtwork = const SampleSleeve('liked'),
  });

  final HomeGreeting greeting;

  /// Null while Home first loads: the greeting alone.
  final HomeContent? content;

  /// Home could not be read: the error block with "Try again".
  final bool failed;

  final HomeArtworkOf artworkOf;

  /// The track in the player: its row is marked (title in the accent).
  final MediaId? currentTrackId;
  final bool playing;

  /// The cover of "Liked songs" (the design's `liked` sleeve).
  final ImageProvider likedSongsArtwork;

  final VoidCallback onSettings;
  final ValueChanged<Album> onOpenAlbum;
  final VoidCallback onOpenLikedSongs;
  final ValueChanged<Track> onPlayTrack;
  final ValueChanged<Track> onTrackOptions;

  /// The empty library's "Find something to play" (Search).
  final VoidCallback onFindMusic;

  /// The empty library's "Scan this phone" (Music access, S-03).
  final VoidCallback onScan;
  final VoidCallback onRetry;

  /// Around the greeting (`A-S10-Home`: `padding: 8px 12px 20px 20px` with
  /// a 44 px button). The kit's button keeps a 48 px target around its
  /// 44 px circle, so the padding gives up 2 px on each side the target
  /// grows into and the circle stays where the artboard draws it.
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(20, 6, 10, 18);

  /// "Jump back in": two columns 8 apart, at the screen margin.
  static const int tileColumns = 2;
  static const double tileGap = OffbeatSpacing.s8;

  /// Space between the end of the content and the top of the dock
  /// (`A-S10-Home`: 120 px of bottom padding, the dock 22 + 64 of it).
  static const double dockGap =
      120 - SimpleDock.bottomMargin - SimpleDock.barHeight;

  /// Bottom padding that keeps the last row clear of the dock, which rises
  /// above a taller system navigation bar (`DockedShellFrame`).
  static double bottomPaddingOf(BuildContext context) =>
      math.max(
        SimpleDock.bottomMargin,
        MediaQuery.viewPaddingOf(context).bottom,
      ) +
      SimpleDock.barHeight +
      dockGap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final content = this.content;

    final header = Padding(
      padding: headerPadding,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(switch (greeting) {
                HomeGreeting.morning => l10n.homeGreetingMorning,
                HomeGreeting.afternoon => l10n.homeGreetingAfternoon,
                HomeGreeting.evening => l10n.homeGreetingEvening,
              }, style: OffbeatType.displayL.copyWith(color: c.text1)),
            ),
          ),
          OffbeatIconButton(
            icon: OffbeatIcons.settings,
            semanticLabel: l10n.homeSettings,
            onPressed: onSettings,
            color: c.text2,
            isLink: true,
          ),
        ],
      ),
    );

    final List<Widget> body;
    if (failed) {
      body = [
        OffbeatEmptyState.error(
          title: l10n.errorStateTitle,
          body: l10n.errorStateBody,
          actions: [
            OffbeatPillButton(
              label: l10n.errorStateRetry,
              onPressed: onRetry,
              variant: OffbeatPillVariant.primary,
            ),
          ],
        ),
      ];
    } else if (content == null) {
      body = const [];
    } else if (content.libraryIsEmpty) {
      body = [
        OffbeatEmptyState(
          title: l10n.emptyLibraryTitle,
          body: l10n.emptyLibraryBody,
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s20,
            OffbeatSpacing.screenMargin,
            0,
          ),
          actions: [
            OffbeatPillButton(
              label: l10n.emptyLibraryFind,
              onPressed: onFindMusic,
              variant: OffbeatPillVariant.primary,
              isLink: true,
            ),
            OffbeatPillButton(
              label: l10n.emptyLibraryScan,
              onPressed: onScan,
              icon: OffbeatIcons.folderOpen,
              isLink: true,
            ),
          ],
        ),
      ];
    } else {
      body = [
        if (content.jumpBackIn.isNotEmpty)
          _jumpBackIn(content.jumpBackIn, l10n),
        OffbeatShelf(
          title: l10n.homeRecentlyAdded,
          children: [
            for (final album in content.recentlyAdded)
              OffbeatCard(
                title: album.title,
                subtitle: album.artist,
                artwork: artworkOf(album.id, large: true),
                onTap: () => onOpenAlbum(album),
              ),
          ],
        ),
        if (content.recentlyPlayed.isNotEmpty) ...[
          OffbeatSectionHeader(title: l10n.homeRecentlyPlayed),
          for (final track in content.recentlyPlayed)
            OffbeatTrackRow(
              title: track.title,
              subtitle: track.artist,
              artwork: artworkOf(track.albumId),
              current: track.id == currentTrackId,
              playing: playing,
              onTap: () => onPlayTrack(track),
              onMore: () => onTrackOptions(track),
            ),
        ],
      ];
    }

    return ColoredBox(
      color: c.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top,
              bottom: bottomPaddingOf(context),
            ),
            sliver: SliverList.list(children: [header, ...body]),
          ),
        ],
      ),
    );
  }

  Widget _jumpBackIn(List<HomeTile> tiles, AppLocalizations l10n) {
    Widget tile(HomeTile tile) => switch (tile) {
      HomeAlbumTile(:final album) => OffbeatTile(
        label: album.title,
        artwork: artworkOf(album.id),
        onTap: () => onOpenAlbum(album),
      ),
      HomeLikedSongsTile() => OffbeatTile(
        label: l10n.likedSongs,
        artwork: likedSongsArtwork,
        onTap: onOpenLikedSongs,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i += tileColumns) ...[
            if (i > 0) const SizedBox(height: tileGap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + tileColumns; j++) ...[
                    if (j > i) const SizedBox(width: tileGap),
                    Expanded(
                      child: j < tiles.length
                          ? tile(tiles[j])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
