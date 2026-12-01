// WI-033 comparison screenshots of the Library against `A-S13-Library`,
// `B-S13-Library` (Low Tide accent, the dock playing "Salt in the Wiring" on
// the Library tab) and `A-S72-EmptyLibrary`, `B-S72-EmptyLibrary` (Brass,
// nothing queued), all dark: the artboard's 390 × 844 phone (54 px status
// bar), the real layouts of each mode with the artboards' sample content
// (pinned Liked songs, Low Tide Radio and Long drive; five playlists), under
// the fade and the mode's dock, with the bundled fonts and the design's
// sample sleeves. Playlists made in the app have no cover yet, so their
// sleeves are the placeholder, as in the app.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/library/presentation/screenshots_test.dart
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
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/accent/animated_accent.dart';
import 'package:offbeat_music/design/components/music/dock_parts.dart';
import 'package:offbeat_music/design/components/music/fade.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/typography.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/domain/playlist_summary.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_access_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_library_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_library_view.dart';
import 'package:offbeat_music/features/playlists/domain/playlist.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-033';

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

final Album _lowTide = Album(
  id: MediaId.mediaStore(1),
  title: 'Low Tide Radio',
  artist: 'Mira Solanke',
  artistId: MediaId.mediaStore(101),
  trackCount: 8,
);

ImageProvider? _artworkOf(MediaId albumId, {bool large = false}) =>
    albumId == _lowTide.id ? const SampleSleeve('lowtide') : null;

PlaylistSummary _playlist(int id, String name, int songs) => PlaylistSummary(
  playlist: Playlist(
    id: id,
    name: name,
    createdAt: DateTime.utc(2026, 11, 1),
    updatedAt: DateTime.utc(2026, 11, 1),
  ),
  trackCount: songs,
);

/// The artboard's playlists (`PLAYLISTS` in `gen/s_shared.js`).
final List<PlaylistSummary> _playlists = [
  _playlist(1, 'Monday, gently', 24),
  _playlist(2, 'Long drive', 58),
  _playlist(3, 'Rain on the window', 30),
  _playlist(4, 'Late shift', 40),
  _playlist(5, 'Offbeat Radio', 50),
];

final LibraryContent _library = LibraryContent(
  sort: LibrarySort.recent,
  layout: LibraryLayout.list,
  pinned: [
    const PinnedLikedSongs(trackCount: 212),
    PinnedAlbum(_lowTide),
    PinnedPlaylist(_playlists[1]),
  ],
  items: LibraryPlaylistItems(_playlists),
  libraryIsEmpty: false,
);

const LibraryContent _empty = LibraryContent(
  sort: LibrarySort.recent,
  layout: LibraryLayout.list,
  pinned: [],
  items: LibraryPlaylistItems([], likedSongs: 0),
  libraryIsEmpty: true,
);

final LibraryActions _actions = LibraryActions(
  onShowList: (_) {},
  onOpenFolders: () {},
  onNewPlaylist: () {},
  onSort: () {},
  onToggleLayout: () {},
  onOpen: (_) {},
  onOptions: (_) {},
  onTogglePin: (_) {},
  onPlaySong: (_, _) {},
  onTrackOptions: (_) {},
  onRetry: () {},
  onAllowAccess: () {},
  onOpenSettings: () {},
  onScan: () {},
);

Widget _view(AppMode mode, LibraryContent content) => switch (mode) {
  AppMode.simple => SimpleLibraryView(
    list: LibraryList.playlists,
    content: content,
    failed: false,
    artworkOf: _artworkOf,
    actions: _actions,
    emptyStep: LibraryAccessStep.ready,
  ),
  AppMode.studio => StudioLibraryView(
    list: LibraryList.playlists,
    content: content,
    failed: false,
    artworkOf: _artworkOf,
    actions: _actions,
    emptyStep: LibraryAccessStep.ready,
  ),
};

/// Artboard, mode, content, whether the dock plays.
final List<(String, AppMode, LibraryContent, bool)> _screens = [
  for (final (mode, tag) in const [
    (AppMode.simple, 'A'),
    (AppMode.studio, 'B'),
  ]) ...[
    ('$tag-S13-Library', mode, _library, true),
    ('$tag-S72-EmptyLibrary', mode, _empty, false),
  ],
];

const DockTrack _dockTrack = DockTrack(
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artwork: SampleSleeve('lowtide'),
);

class _Phone extends StatelessWidget {
  const _Phone(this.mode, this.screen, {required this.playing});

  final AppMode mode;
  final Widget screen;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final simple = mode == AppMode.simple;
    final track = playing ? _dockTrack : null;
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
                      currentTab: ShellTab.library,
                      onTabSelected: (_) {},
                      track: track,
                      playing: playing,
                      progress: 0.38,
                      showTrackTitle: false,
                      onOpenPlayer: () {},
                      onPlayPause: () {},
                    )
                  : StudioDock(
                      currentTab: ShellTab.library,
                      onTabSelected: (_) {},
                      track: track,
                      playing: playing,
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

  for (final (artboard, mode, content, playing) in _screens) {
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
          child: RepaintBoundary(
            key: key,
            child: _Phone(mode, _view(mode, content), playing: playing),
          ),
        ),
        // S-13 is drawn in Low Tide's accent, S-72 in Brass (nothing plays).
        theme: playing
            ? accentTheme()
            : themeWithAccent(OffbeatTheme.dark, AccentPalette.fallback),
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
