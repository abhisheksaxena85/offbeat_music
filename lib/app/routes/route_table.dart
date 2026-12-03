import '../../features/settings/domain/settings_values.dart';

/// The tabs of the two shells (ADR-003), in bar order. Simple has Home,
/// Search and Library; Studio adds Studio and You.
enum ShellTab {
  home('S-10', 'Home', 'home'),
  search('S-11', 'Search', 'search'),
  library('S-13', 'Library', 'library'),
  studio('S-14', 'Studio', 'studio', studioOnly: true),
  you('S-15', 'You', 'you', studioOnly: true);

  const ShellTab(
    this.screenId,
    this.name,
    this.segment, {
    this.studioOnly = false,
  });

  /// The screen's ID in `screen-inventory.md`.
  final String screenId;

  /// The screen's name in `screen-inventory.md` (not shown to people).
  final String name;

  /// The tab's path segment: `/s/<segment>`, `/x/<segment>`.
  final String segment;

  /// Only the Studio shell has this tab.
  final bool studioOnly;

  bool isIn(AppMode mode) => mode == AppMode.studio || !studioOnly;

  /// The tabs of [mode]'s shell, in bar order.
  static List<ShellTab> of(AppMode mode) => [
    for (final tab in values)
      if (tab.isIn(mode)) tab,
  ];
}

/// A screen inside a shell, registered under **every** tab of each shell
/// that has it, so a tab keeps its own stack (ADR-003) and the same screen
/// sits at the same path in both shells (`/s/library/album/7` and
/// `/x/library/album/7`).
final class ShellScreen {
  const ShellScreen(
    this.screenId,
    this.name,
    this.path, {
    this.studioOnly = false,
    this.inSimpleSettings = false,
    this.aboveShell = false,
    this.children = const [],
  });

  /// The screen's ID in `screen-inventory.md`.
  final String screenId;

  /// The screen's name in `screen-inventory.md` (not shown to people).
  final String name;

  /// Path below its parent, without a leading slash (`album/:albumId`).
  final String path;

  /// Only the Studio shell has this screen.
  final bool studioOnly;

  /// A Studio-only page whose settings Simple keeps inside its Settings
  /// (S-51, S-61: "○" in the inventory's A column), so opening it in Simple
  /// lands on Settings instead of Home (WI-027 AC4).
  final bool inSimpleSettings;

  /// Shown above the shell (on the root navigator, the dock covered), like
  /// Now Playing (ADR-003) and the sheets. Its children are too.
  final bool aboveShell;

  /// Screens opened from this one, below its path.
  final List<ShellScreen> children;

  bool isIn(AppMode mode) => mode == AppMode.studio || !studioOnly;

  /// The inventory ID and name, as the placeholder shows them.
  String get label => '$screenId $name';

  /// [path] below [base] with each `:name` replaced from [params], e.g.
  /// `ShellScreens.album.locationUnder('/s/home', {'albumId': '7'})`.
  String locationUnder(String base, [Map<String, String> params = const {}]) {
    final segments = [
      for (final segment in path.split('/'))
        if (segment.startsWith(':'))
          Uri.encodeComponent(
            params[segment.substring(1)] ??
                (throw ArgumentError.value(
                  params,
                  'params',
                  'missing ${segment.substring(1)} for $path',
                )),
          )
        else
          segment,
    ];
    return '$base/${segments.join('/')}';
  }
}

/// Every screen of `screen-inventory.md` that is a route inside the shells
/// (WI-027). Placeholders until each screen's work item builds it. The
/// inventory entries without a route here, and why, are listed in WI-027
/// ("Route table").
abstract final class ShellScreens {
  static const searchResults = ShellScreen('S-12', 'Search results', 'results');

  /// [searchResults]' query parameters: the words to search (`q`), or the
  /// genre a browse tile shows (`genre`; WI-032, owner decision 2026-12-01).
  static const String searchQueryParameter = 'q';
  static const String searchGenreParameter = 'genre';

  /// [searchResults] below [base] (a tab), with [query] or [genre] when
  /// given: `/s/search/results?q=low%20tide`.
  static String searchResultsUnder(
    String base, {
    String? query,
    String? genre,
  }) {
    final parameters = {
      searchQueryParameter: ?query,
      searchGenreParameter: ?genre,
    };
    return Uri(
      path: searchResults.locationUnder(base),
      queryParameters: parameters.isEmpty ? null : parameters,
    ).toString();
  }

  static const album = ShellScreen('S-20', 'Album', 'album/:albumId');
  static const playlistEdit = ShellScreen('S-63', 'Edit playlist', 'edit');
  static const smartPlaylistRules = ShellScreen(
    'S-52',
    'Smart playlist',
    'rules',
    studioOnly: true,
  );

  /// The `playlistId` of "Liked songs" ([playlist]): not an app playlist,
  /// so it has no number (owner decision 2026-12-01, WI-030).
  static const String likedSongsId = 'liked';

  /// The `playlistId` of a daily mix ([playlist]): mixes are made on the
  /// phone each day (Studio Home, WI-031), not stored, so the id is the
  /// mix's own (`genre:jazz`, `library:1`) behind `mix:`; S-21 finds the mix
  /// among the day's mixes.
  static String dailyMixPlaylistId(String mixId) => 'mix:$mixId';

  static const playlist = ShellScreen(
    'S-21',
    'Playlist',
    'playlist/:playlistId',
    children: [playlistEdit, smartPlaylistRules],
  );
  static const newPlaylist = ShellScreen(
    'S-63',
    'New playlist',
    'new-playlist',
  );
  static const newSmartPlaylist = ShellScreen(
    'S-52',
    'New smart playlist',
    'new-smart-playlist',
    studioOnly: true,
  );
  static const artist = ShellScreen('S-22', 'Artist', 'artist/:artistId');

  /// The `genre` of a mood ([genre]): S-23 shows a mood as the genres of
  /// its group (Studio Home's mood chips, WI-031), `mood:focus` and so on.
  static String moodGenreId(String mood) => 'mood:$mood';

  static const genre = ShellScreen(
    'S-23',
    'Genre',
    'genre/:genre',
    studioOnly: true,
  );
  static const folders = ShellScreen(
    'S-24',
    'Folders',
    'folders',
    studioOnly: true,
  );
  static const history = ShellScreen(
    'S-26',
    'History',
    'history',
    studioOnly: true,
  );
  static const equalizer = ShellScreen(
    'S-50',
    'Equalizer',
    'equalizer',
    studioOnly: true,
  );
  static const playbackSettings = ShellScreen(
    'S-51',
    'Playback settings',
    'playback',
    studioOnly: true,
    inSimpleSettings: true,
  );
  static const settings = ShellScreen('S-60', 'Settings', 'settings');
  static const appearance = ShellScreen(
    'S-61',
    'Appearance',
    'appearance',
    studioOnly: true,
    inSimpleSettings: true,
  );
  static const listeningStats = ShellScreen(
    'S-62',
    'Listening stats',
    'stats',
    studioOnly: true,
  );

  // Above the shell.
  static const addToPlaylist = ShellScreen(
    'S-35',
    'Add to playlist',
    'add-to-playlist',
    aboveShell: true,
  );
  static const trackInfo = ShellScreen(
    'S-54',
    'Track info',
    'info',
    studioOnly: true,
    aboveShell: true,
  );
  static const tagEditor = ShellScreen(
    'S-53',
    'Tag editor',
    'tags',
    studioOnly: true,
    aboveShell: true,
  );
  static const trackOptions = ShellScreen(
    'S-34',
    'Track options',
    'track/:trackId',
    aboveShell: true,
    children: [addToPlaylist, trackInfo, tagEditor],
  );
  static const sleepTimer = ShellScreen(
    'S-36',
    'Sleep timer',
    'sleep-timer',
    aboveShell: true,
  );
  static const outputDevice = ShellScreen(
    'S-37',
    'Output device',
    'output',
    studioOnly: true,
    aboveShell: true,
  );

  /// S-40, full screen above the shell; its Up next tile opens Up Next
  /// over it (WI-044).
  static const carMode = ShellScreen(
    'S-40',
    'Car mode',
    'car-mode',
    studioOnly: true,
    aboveShell: true,
    children: [upNext],
  );

  /// S-39, full screen above the shell (WI-060): from the Studio tab and
  /// from Now Playing's tools, closing back to where it was opened.
  static const visualizer = ShellScreen(
    'S-39',
    'Visualizer',
    'visualizer',
    studioOnly: true,
    aboveShell: true,
  );
  static const upNext = ShellScreen(
    'S-32',
    'Up Next',
    'up-next',
    aboveShell: true,
  );
  static const lyricShareCard = ShellScreen(
    'S-38',
    'Lyric share card',
    'share',
    studioOnly: true,
    aboveShell: true,
  );
  static const lyrics = ShellScreen(
    'S-33',
    'Lyrics',
    'lyrics',
    aboveShell: true,
    children: [lyricShareCard],
  );

  /// S-30, full screen above the shell (ADR-003), with what it opens.
  static const nowPlaying = ShellScreen(
    'S-30',
    'Now Playing',
    'now-playing',
    aboveShell: true,
    children: [
      upNext,
      lyrics,
      trackOptions,
      sleepTimer,
      outputDevice,
      visualizer,
    ],
  );

  /// The screens registered below each tab, in match order.
  static const all = <ShellScreen>[
    searchResults,
    album,
    artist,
    playlist,
    newPlaylist,
    newSmartPlaylist,
    genre,
    folders,
    history,
    equalizer,
    playbackSettings,
    settings,
    appearance,
    listeningStats,
    nowPlaying,
    trackOptions,
    sleepTimer,
    outputDevice,
    carMode,
    visualizer,
  ];

  /// The screens [segments] (a path below a tab, split at `/`) names, from
  /// the outermost, matched as the router does: literal segments exactly,
  /// `:name` segments by anything; `[]` for the tab itself, null when no
  /// screen has that path.
  static List<ShellScreen>? match(List<String> segments) =>
      _match(all, segments);

  static List<ShellScreen>? _match(
    List<ShellScreen> screens,
    List<String> segments,
  ) {
    if (segments.isEmpty) return const [];
    for (final screen in screens) {
      final parts = screen.path.split('/');
      if (parts.length > segments.length) continue;
      var matches = true;
      for (var i = 0; i < parts.length && matches; i++) {
        matches = parts[i].startsWith(':') || parts[i] == segments[i];
      }
      if (!matches) continue;
      final rest = _match(screen.children, segments.sublist(parts.length));
      if (rest != null) return [screen, ...rest];
    }
    return null;
  }
}
