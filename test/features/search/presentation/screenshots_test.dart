// WI-032 comparison screenshots of Search against `A-S11-Search`,
// `A-S12-Results`, `A-S73-NoResults` (Simple) and `B-S11-Search`,
// `B-S12-Results`, `B-S73-NoResults` (Studio), all dark: the artboard's
// 390 × 844 phone (54 px status bar), the real layouts of each mode with
// the artboards' sample content, under the fade and the mode's dock on the
// Search tab playing "Salt in the Wiring",
// with the bundled fonts, the design's sample sleeves and the Low Tide
// accent of the artboards.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/search/presentation/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/shared/dock_playback.dart';
import 'package:offbeat_music/app/shells/simple/simple_dock.dart';
import 'package:offbeat_music/app/shells/studio/studio_dock.dart';
import 'package:offbeat_music/design/components/music/dock_parts.dart';
import 'package:offbeat_music/design/components/music/fade.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/tokens/typography.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/genre.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/search/domain/search_results.dart';
import 'package:offbeat_music/features/search/domain/search_text.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_parts.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_screen_controller.dart';
import 'package:offbeat_music/features/search/presentation/simple/simple_search_results_view.dart';
import 'package:offbeat_music/features/search/presentation/simple/simple_search_view.dart';
import 'package:offbeat_music/features/search/presentation/studio/studio_search_results_view.dart';
import 'package:offbeat_music/features/search/presentation/studio/studio_search_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';
import '../../library/domain/fixtures.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-032';

/// The artboard's phone and its status bar.
const Size _phone = Size(390, 844);
const double _statusBar = 54;

Future<void> _loadFonts() async {
  await (FontLoader(OffbeatType.fontFamily)..addFont(
        rootBundle.load('assets/fonts/BricolageGrotesque-Variable.ttf'),
      ))
      .load();
  await (FontLoader('packages/flutter_lucide/lucide')..addFont(
        rootBundle.load('packages/flutter_lucide/lib/fonts/lucide.ttf'),
      ))
      .load();
}

Future<List<int>> _png(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

/// Sample albums by id number, with their sample sleeve (`BROWSE`'s and
/// the results' sleeves; `halfblue` is not among the app's sample sleeves
/// and paints a plain square).
final Map<int, (Album, String)> _albums = {
  for (final (n, title, sleeve) in const [
    (1, 'Low Tide Radio', 'lowtide'),
    (2, 'Rain', 'mix-rain'),
    (3, 'Half Blue', 'halfblue'),
    (4, 'Night Bus to Nowhere', 'nightbus'),
    (5, 'Kitchen Dancing', 'kitchen'),
    (6, 'Marine Drive, 2 a.m.', 'marine'),
    (7, 'Velvet Static', 'velvet'),
  ])
    n: (
      Album(
        id: MediaId.mediaStore(n),
        title: title,
        artist: 'Mira Solanke',
        artistId: MediaId.mediaStore(101),
        trackCount: 10,
      ),
      sleeve,
    ),
};

Album _album(int n) => _albums[n]!.$1;

ImageProvider? _artworkOf(MediaId albumId) {
  for (final (album, sleeve) in _albums.values) {
    if (album.id == albumId) return SampleSleeve(sleeve);
  }
  return null;
}

Track _track(int n, String title, [int seconds = 245]) =>
    sampleTrack().copyWith(
      duration: Duration(seconds: seconds),
      id: MediaId.mediaStore(1000 + n),
      title: title,
      artist: 'Mira Solanke',
      albumId: _album(1).id,
      album: _album(1).title,
    );

final List<BrowseTile> _tiles = [
  for (final (name, album) in const [
    ('Unwind', 2),
    ('Jazz', 3),
    ('Electronic', 4),
    ('Indie', 5),
    ('Film songs', 6),
    ('Soul', 7),
  ])
    BrowseTile(Genre(name: name, trackCount: 10), _album(album)),
];

final SearchResults _results = SearchResults(
  query: 'low tide',
  top: AlbumHit(_album(1), MatchTier.exact),
  songs: [_track(1, 'Low Tide Radio', 245), _track(2, 'Slack Water', 302)],
  lyrics: [
    LyricMatch(
      _track(3, 'Salt in the Wiring'),
      const LyricLine(
        text: 'Low tide radio, play it slow',
        highlights: [TextSpanRange(0, 8)],
        isPhrase: true,
      ),
    ),
  ],
  artists: [
    Artist(
      id: MediaId.mediaStore(101),
      name: 'Mira Solanke',
      albumCount: 3,
      trackCount: 30,
    ),
  ],
);

final SearchResultActions _actions = SearchResultActions(
  onOpenHit: (_) {},
  onPlayHit: (_) => () {},
  onPlaySong: (_, _) {},
  onTrackOptions: (_) {},
  onOpenAlbum: (_) {},
  onOpenArtist: (_) {},
  onOpenPlaylist: (_) {},
);

Widget _resultsView(AppMode mode, String text, SearchView view) {
  final controller = TextEditingController(text: text);
  final state = SearchState(text: text, view: view);
  return switch (mode) {
    AppMode.simple => SimpleSearchResultsView(
      textController: controller,
      state: state,
      recent: const [],
      artworkOf: _artworkOf,
      actions: _actions,
      onBack: () {},
      onChanged: (_) {},
      onSubmitted: (_) {},
      onClear: () {},
      onSuggestion: (_) {},
      onRetry: () {},
      onOpenRecent: (_) {},
      onRemoveRecent: (_) {},
      onClearRecent: () {},
    ),
    AppMode.studio => StudioSearchResultsView(
      textController: controller,
      state: state,
      recent: const [],
      artworkOf: _artworkOf,
      actions: _actions,
      onBack: () {},
      onChanged: (_) {},
      onSubmitted: (_) {},
      onClear: () {},
      onFilter: (_) {},
      onSuggestion: (_) {},
      onRetry: () {},
      onOpenRecent: (_) {},
      onRemoveRecent: (_) {},
      onClearRecent: () {},
    ),
  };
}

Widget _searchView(AppMode mode) {
  const recent = ['low tide', 'juno varela', 'songs for rain'];
  return switch (mode) {
    AppMode.simple => SimpleSearchView(
      recent: recent,
      tiles: _tiles,
      artworkOf: _artworkOf,
      onOpenField: () {},
      onOpenRecent: (_) {},
      onRemoveRecent: (_) {},
      onClearRecent: () {},
      onOpenTile: (_) {},
    ),
    AppMode.studio => StudioSearchView(
      recent: recent,
      tiles: _tiles,
      artworkOf: _artworkOf,
      onOpenField: () {},
      onOpenRecent: (_) {},
      onRemoveRecent: (_) {},
      onClearRecent: () {},
      onOpenTile: (_) {},
    ),
  };
}

/// The artboards' screens: (artboard, mode, screen).
final List<(String, AppMode, Widget Function())> _screens = [
  for (final (mode, tag) in const [
    (AppMode.simple, 'A'),
    (AppMode.studio, 'B'),
  ]) ...[
    ('$tag-S11-Search', mode, () => _searchView(mode)),
    (
      '$tag-S12-Results',
      mode,
      () => _resultsView(mode, 'low tide', SearchFound(_results)),
    ),
    (
      '$tag-S73-NoResults',
      mode,
      () => _resultsView(
        mode,
        'lwo tdie raido',
        const SearchNoResults('lwo tdie raido', ['low tide radio']),
      ),
    ),
  ],
];

const DockTrack _dockTrack = DockTrack(
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artwork: SampleSleeve('lowtide'),
);

/// The phone: [screen] under the fade and [mode]'s dock, placed as the
/// shell places them (`DockedShellFrame`); the dock sits 22 px from the
/// bottom.
class _Phone extends StatelessWidget {
  const _Phone(this.mode, this.screen);

  final AppMode mode;
  final Widget screen;

  @override
  Widget build(BuildContext context) {
    final simple = mode == AppMode.simple;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: _phone,
        padding: const EdgeInsets.only(top: _statusBar),
        viewPadding: const EdgeInsets.only(top: _statusBar),
      ),
      child: SizedBox.fromSize(
        size: _phone,
        child: Stack(
          children: [
            Positioned.fill(child: screen),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: simple
                  ? const OffbeatFade()
                  : const OffbeatFade(height: OffbeatFade.studioHeight),
            ),
            Positioned(
              left: simple ? SimpleDock.sideMargin : StudioDock.sideMargin,
              right: simple ? SimpleDock.sideMargin : StudioDock.sideMargin,
              bottom: OffbeatDockGeometry.bottomMargin,
              child: simple
                  ? SimpleDock(
                      currentTab: ShellTab.search,
                      onTabSelected: (_) {},
                      track: _dockTrack,
                      playing: true,
                      progress: 0.38,
                      showTrackTitle: false,
                      onOpenPlayer: () {},
                      onPlayPause: () {},
                    )
                  : StudioDock(
                      currentTab: ShellTab.search,
                      onTabSelected: (_) {},
                      track: _dockTrack,
                      playing: true,
                      progress: 0.38,
                      showTrackTitle: false,
                      onOpenPlayer: () {},
                      onPlayPause: () {},
                      onPrevious: () {},
                      onNext: () {},
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final (artboard, mode, screen) in _screens) {
    testWidgets(artboard, (tester) async {
      // flutter_test draws shadows without their blur by default; the
      // screenshot shows them as a phone does. Restored before the test
      // ends (the framework checks it).
      debugDisableShadows = false;
      final key = GlobalKey();
      await pumpControl(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(key: key, child: _Phone(mode, screen())),
        ),
        theme: accentTheme(),
        size: _phone,
        disableAnimations: true,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final png = await _png(tester, key);
      debugDisableShadows = true;
      expect(png, isNotEmpty);
      if (_write) {
        Directory(_outDir).createSync(recursive: true);
        File('$_outDir/$artboard.png').writeAsBytesSync(png);
      }
    });
  }
}
