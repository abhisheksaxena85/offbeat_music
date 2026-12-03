import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/routes/route_table.dart';
import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/chips.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/card.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/shelf.dart';
import '../../../../design/components/sleeves/sample_sleeves.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/album.dart';
import '../../../library/domain/library_listings.dart';
import '../../../library/domain/media_id.dart';
import '../../../library/domain/playlist_summary.dart';
import '../../../library/domain/track.dart';
import '../../../player/data/playback_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../shared/daily_mixes.dart';
import '../shared/home_content.dart';
import '../shared/home_controller.dart';
import '../shared/home_moods.dart';
import '../shared/home_sections_controller.dart';
import '../shared/home_tiles.dart';
import '../../../library/presentation/shared/song_artwork.dart';
import '../../../library/presentation/shared/display_names.dart';

/// Studio's Home (S-10 `B-S10-Home`; S-76 `B-S76a-LightHome` in the light
/// theme), WI-031: the greeting with History and Settings, the mood chips,
/// "Jump back in" (four tiles), "Daily mixes", "New for you" (the albums
/// added last), the stats teaser and "Recently played", from the shared
/// Home controller ([homeControllerProvider]) and the Studio sections
/// (`home_sections_controller.dart`). An empty library shows the S-72
/// block under the greeting instead, as Simple's Home does.
///
/// Opens, below `/x/home`: History (S-26), Settings, a mood's genres (S-23,
/// [ShellScreens.moodGenreId]), an album (S-20), a playlist, "Liked songs"
/// and a mix (S-21, [ShellScreens.likedSongsId],
/// [ShellScreens.dailyMixPlaylistId]),
/// Listening stats (S-62) and Track options (S-34); "See all" next to "New
/// for you" goes to the Library tab. A track row plays the list from that
/// track.
class StudioHomePage extends ConsumerWidget {
  const StudioHomePage({super.key});

  /// Where Studio's Home is; the screens it opens go below it.
  static final String location = AppRoutes.home(AppMode.studio);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final greeting = ref.watch(homeGreetingProvider);
    final home = ref.watch(homeControllerProvider);
    final moods = ref.watch(homeMoodsProvider).value ?? const <HomeMood>[];
    final mixes = ref.watch(homeDailyMixesProvider).value ?? const [];
    final week = ref.watch(homeWeekListeningProvider).value;
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));

    void open(String location) => context.push(location);
    String under(ShellScreen screen, [Map<String, String> params = const {}]) =>
        screen.locationUnder(StudioHomePage.location, params);

    return StudioHomeView(
      greeting: greeting,
      content: home.value,
      failed: home.hasError && !home.hasValue,
      moods: moods,
      mixes: mixes,
      week: week,
      artworkOf: files == null
          ? _noArtwork
          : (albumId, {large = false}) =>
                FileImage(files(albumId, large: large)),
      currentTrackId: current == null ? null : MediaId.tryParse(current),
      playing: playing,
      onHistory: () => open(under(ShellScreens.history)),
      onSettings: () => open(under(ShellScreens.settings)),
      onMood: (mood) => open(
        under(ShellScreens.genre, {
          'genre': ShellScreens.moodGenreId(mood.name),
        }),
      ),
      onOpenAlbum: (album) =>
          open(under(ShellScreens.album, {'albumId': album.id.value})),
      onOpenLikedSongs: () => open(
        under(ShellScreens.playlist, {'playlistId': ShellScreens.likedSongsId}),
      ),
      onOpenPlaylist: (playlist) => open(
        under(ShellScreens.playlist, {'playlistId': '${playlist.playlist.id}'}),
      ),
      onOpenMix: (mix) => open(
        under(ShellScreens.playlist, {
          'playlistId': ShellScreens.dailyMixPlaylistId(mix.id),
        }),
      ),
      onSeeAllNew: () =>
          context.go(AppRoutes.tab(AppMode.studio, ShellTab.library)),
      onStats: () => open(under(ShellScreens.listeningStats)),
      onPlayTrack: (track) =>
          ref.read(homeControllerProvider.notifier).playRecentlyPlayed(track),
      onTrackOptions: (track) =>
          open(under(ShellScreens.trackOptions, {'trackId': track.id.value})),
      onFindMusic: () =>
          context.go(AppRoutes.tab(AppMode.studio, ShellTab.search)),
      onScan: () => open(AppRoutes.musicAccess),
      onRetry: () => ref.invalidate(homeControllerProvider),
    );
  }

  static ImageProvider? _noArtwork(MediaId albumId, {bool large = false}) =>
      null;
}

/// The layout of [StudioHomePage], given its content (tests and the
/// comparison screenshots build it with fictional data).
class StudioHomeView extends StatelessWidget {
  const StudioHomeView({
    super.key,
    required this.greeting,
    required this.content,
    required this.artworkOf,
    required this.onHistory,
    required this.onSettings,
    required this.onMood,
    required this.onOpenAlbum,
    required this.onOpenLikedSongs,
    required this.onOpenMix,
    required this.onSeeAllNew,
    required this.onStats,
    required this.onPlayTrack,
    required this.onTrackOptions,
    required this.onFindMusic,
    required this.onScan,
    required this.onRetry,
    this.failed = false,
    this.moods = const [],
    this.mixes = const [],
    this.week,
    this.currentTrackId,
    this.playing = false,
    this.likedSongsArtwork = const SampleSleeve('liked'),
    this.mixCoverOf = defaultMixCover,
    this.onOpenPlaylist,
  });

  final HomeGreeting greeting;

  /// Null while Home first loads: the greeting alone.
  final HomeContent? content;

  /// Home could not be read: the error block with "Try again".
  final bool failed;

  /// The mood chips after "For you"; none leaves the chip row out.
  final List<HomeMood> moods;

  /// Today's mixes; none (a library under 30 tracks) leaves the section
  /// out.
  final List<DailyMix> mixes;

  /// This week's listening for the stats teaser; null (not read yet)
  /// leaves the teaser out.
  final ListeningSummary? week;

  final HomeArtworkOf artworkOf;

  /// The track in the player: its row is marked (title in the accent).
  final MediaId? currentTrackId;
  final bool playing;

  /// The cover of "Liked songs" (the design's `liked` sleeve).
  final ImageProvider likedSongsArtwork;

  /// The cover of the mix at a position on the shelf.
  final ImageProvider Function(int index) mixCoverOf;

  final VoidCallback onHistory;
  final VoidCallback onSettings;
  final ValueChanged<HomeMood> onMood;
  final ValueChanged<Album> onOpenAlbum;
  final VoidCallback onOpenLikedSongs;

  /// A playlist tile (WI-055); null leaves playlist tiles without an action.
  final ValueChanged<PlaylistSummary>? onOpenPlaylist;
  final ValueChanged<DailyMix> onOpenMix;
  final VoidCallback onSeeAllNew;
  final VoidCallback onStats;
  final ValueChanged<Track> onPlayTrack;
  final ValueChanged<Track> onTrackOptions;

  /// The empty library's "Find something to play" (Search).
  final VoidCallback onFindMusic;

  /// The empty library's "Scan this phone" (Music access, S-03).
  final VoidCallback onScan;
  final VoidCallback onRetry;

  /// Mix covers: the design's generated two-colour sleeves
  /// (`design-direction.md` §1, element 5), one per shelf position, so the
  /// day's six mixes have six different covers.
  static const List<String> mixCovers = [
    'mix-monday',
    'mix-rain',
    'mix-late',
    'mix-drive',
    'summer',
    'velvet',
  ];

  static ImageProvider defaultMixCover(int index) =>
      SampleSleeve(mixCovers[index % mixCovers.length]);

  /// "Jump back in" tiles Studio shows (`B-S10-Home`: a 2 × 2 grid).
  static const int tiles = 4;

  /// The cards of both shelves (`B-S10-Home`: 132 px).
  static const double cardSize = 132;

  /// Around the greeting (`B-S10-Home`: `padding: 4px 12px 8px 20px` with
  /// two 44 px buttons). The kit's buttons keep a 48 px target around
  /// their 44 px circle, so the padding gives up the 2 px on each side the
  /// target grows into, and below it the 6 px the chips' 48 px targets
  /// grow above their 36 px pills: the circles and pills stay where the
  /// artboard draws them.
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(20, 2, 10, 0);

  /// Between the chip row and the tiles (`margin-bottom: 8px`, less the
  /// 6 px the chips' targets reach below their pills).
  static const double chipsGap =
      8 - (OffbeatPressable.minTarget - OffbeatChip.height) / 2;

  /// Space above the section headings (`K.head` with `mt: 20`).
  static const double sectionTop = OffbeatSpacing.s20;

  /// Space between the end of the content and the bottom of the screen
  /// (`B-S10-Home`: 172 px of bottom padding, 22 of it the dock's margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// Bottom padding that keeps the last row clear of the dock, which rises
  /// above a taller system navigation bar (`DockedShellFrame`).
  static double bottomPaddingOf(BuildContext context) =>
      OffbeatDockGeometry.bottomOf(context) + dockClearance;

  /// The title of [mix] ("Jazz mix", "Daily mix 1").
  static String mixTitle(AppLocalizations l10n, DailyMix mix) =>
      switch (mix.kind) {
        GenreMixKind(:final genre) => l10n.homeGenreMix(genre),
        LibraryMixKind(:final number) => l10n.homeLibraryMix(number),
      };

  /// The line under [mix]: its main artists.
  static String mixArtists(AppLocalizations l10n, DailyMix mix) {
    final artists = mix.leadArtists;
    return switch (artists.length) {
      0 => '',
      1 => displayArtist(artists.first, l10n),
      2 => l10n.homeMixArtistsTwo(
        displayArtist(artists[0], l10n),
        displayArtist(artists[1], l10n),
      ),
      _ => l10n.homeMixArtistsMore(
        displayArtist(artists[0], l10n),
        displayArtist(artists[1], l10n),
      ),
    };
  }

  /// [listened] as the teaser says it: "45 min", "2 hr", "6 hr 12 min"
  /// (whole minutes, rounded down).
  static String listenedText(AppLocalizations l10n, Duration listened) {
    final minutes = listened.inMinutes;
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return l10n.homeListenedMinutes(minutes);
    if (rest == 0) return l10n.homeListenedHours(hours);
    return l10n.homeListenedHoursMinutes(hours, rest);
  }

  static String moodLabel(AppLocalizations l10n, HomeMood mood) =>
      switch (mood) {
        HomeMood.focus => l10n.homeMoodFocus,
        HomeMood.energy => l10n.homeMoodEnergy,
        HomeMood.unwind => l10n.homeMoodUnwind,
        HomeMood.commute => l10n.homeMoodCommute,
      };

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
              }, style: OffbeatType.displayM.copyWith(color: c.text1)),
            ),
          ),
          OffbeatIconButton(
            icon: OffbeatIcons.clock,
            semanticLabel: l10n.homeHistory,
            onPressed: onHistory,
            color: c.text2,
            isLink: true,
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
        const SizedBox(height: OffbeatSpacing.s8),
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
            OffbeatSpacing.s24,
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
      final tiles = content.jumpBackIn.take(StudioHomeView.tiles).toList();
      final week = this.week;
      body = [
        if (moods.isNotEmpty) ...[
          OffbeatChipRow(
            chips: [
              OffbeatChip(
                label: l10n.homeMoodForYou,
                selected: true,
                onPressed: () {},
              ),
              for (final mood in moods)
                OffbeatChip(
                  label: moodLabel(l10n, mood),
                  onPressed: () => onMood(mood),
                ),
            ],
          ),
          const SizedBox(height: chipsGap),
        ] else
          const SizedBox(height: OffbeatSpacing.s8),
        if (tiles.isNotEmpty)
          HomeTileGrid(
            tiles: tiles,
            artworkOf: artworkOf,
            likedSongsArtwork: likedSongsArtwork,
            onOpenAlbum: onOpenAlbum,
            onOpenLikedSongs: onOpenLikedSongs,
            onOpenPlaylist: onOpenPlaylist,
          ),
        if (mixes.isNotEmpty)
          OffbeatShelf(
            title: l10n.homeDailyMixes,
            headerTop: sectionTop,
            children: [
              for (final (i, mix) in mixes.indexed)
                OffbeatCard(
                  title: mixTitle(l10n, mix),
                  subtitle: mixArtists(l10n, mix),
                  artwork: mixCoverOf(i),
                  size: cardSize,
                  onTap: () => onOpenMix(mix),
                ),
            ],
          ),
        OffbeatShelf(
          title: l10n.homeNewForYou,
          headerTop: sectionTop,
          linkLabel: l10n.homeSeeAll,
          linkSemanticLabel: l10n.homeSeeAllNewForYou,
          onLink: onSeeAllNew,
          children: [
            for (final album in content.recentlyAdded)
              OffbeatCard(
                title: album.title,
                subtitle: displayArtist(album.artist, l10n),
                artwork: artworkOf(album.id, large: true),
                size: cardSize,
                onTap: () => onOpenAlbum(album),
              ),
          ],
        ),
        if (week != null)
          _StatsTeaser(
            title: l10n.homeStatsThisWeek(listenedText(l10n, week.listened)),
            subtitle: week.topArtist == null
                ? l10n.homeStatsSee
                : l10n.homeStatsMostly(displayArtist(week.topArtist, l10n)),
            onPressed: onStats,
          ),
        if (content.recentlyPlayed.isNotEmpty) ...[
          OffbeatSectionHeader(
            title: l10n.homeRecentlyPlayed,
            top: sectionTop,
            linkLabel: l10n.homeHistory,
            onLink: onHistory,
          ),
          for (final track in content.recentlyPlayed)
            OffbeatTrackRow(
              title: track.title,
              subtitle: displayArtist(track.artist, l10n),
              artwork: songArtwork(track, artworkOf),
              duration: track.duration,
              trailing: OffbeatTrackTrailing.both,
              density: OffbeatRowDensity.studio,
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
}

/// The stats teaser (`B-S10-Home`): a `surface-1` card, 14 px corners,
/// with a chart icon, this week's listening time, the top artist and a
/// chevron; one link to Listening stats (S-62).
///
/// The artboard draws the chart icon in the accent; `design-direction.md`
/// §2.2 does not list it among the accent's places, so it is `text-2`.
class _StatsTeaser extends StatelessWidget {
  const _StatsTeaser({
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final VoidCallback onPressed;

  /// `margin: 24px 20px 0; padding: 14px 16px; gap: 14px`.
  static const EdgeInsets margin = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s24,
    OffbeatSpacing.screenMargin,
    0,
  );
  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: OffbeatSpacing.s16,
    vertical: 14,
  );
  static const double gap = 14;
  static const double iconSize = 24;
  static const double chevronSize = 20;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: margin,
      child: OffbeatPressable(
        onPressed: onPressed,
        isLink: true,
        semanticLabel: '$title. $subtitle',
        excludeChildSemantics: true,
        builder: (context, states) {
          final pressed = states.contains(WidgetState.pressed);
          return FocusRing(
            visible: states.contains(WidgetState.focused),
            radius: OffbeatRadii.card,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: pressed ? c.surface2 : c.surface1,
                borderRadius: BorderRadius.circular(OffbeatRadii.card),
              ),
              child: Padding(
                padding: padding,
                child: Row(
                  children: [
                    OffbeatIcon(
                      OffbeatIcons.chartNoAxesColumn,
                      size: iconSize,
                      color: c.text2,
                    ),
                    const SizedBox(width: gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: OffbeatType.bodyL.copyWith(color: c.text1),
                          ),
                          Text(
                            subtitle,
                            style: OffbeatType.label.copyWith(
                              fontWeight: FontWeight.w400,
                              color: c.text2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: gap),
                    OffbeatIcon(
                      OffbeatIcons.chevronRight,
                      size: chevronSize,
                      color: c.text3,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
