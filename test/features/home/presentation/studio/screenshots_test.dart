// WI-031 comparison screenshots of Studio Home against `B-S10-Home` (dark)
// and `B-S76a-LightHome` (light): the artboard's 390 × 844 phone (54 px
// status bar), the real layout (`StudioHomeView`) under the 210 px fade
// and the Studio dock playing "Salt in the Wiring" on Home, with the
// bundled fonts, the design's sample sleeves and the Low Tide accent of the
// artboards.
//
// Real Home shows library data where the artboard shows sample data, in
// the same layout: the four tiles are albums and "Liked songs" (WI-030's
// owner decision), the mixes are generated ("Indie mix", "Folk mix",
// "Daily mix 1" with their artists in place of "Monday, gently" / "Soft,
// slow starts"), the mood chips are the moods the library has, "New for
// you" is the albums added last, and the stats teaser reads this week.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/home/presentation/studio/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/shared/dock_playback.dart';
import 'package:offbeat_music/app/shells/studio/studio_dock.dart';
import 'package:offbeat_music/design/components/music/fade.dart';
import 'package:offbeat_music/design/tokens/typography.dart';
import 'package:offbeat_music/features/home/presentation/shared/daily_mixes.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_content.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_moods.dart';
import 'package:offbeat_music/features/home/presentation/studio/studio_home_page.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

import '../../../../design/components/controls/harness.dart';
import '../../../../design/components/music/support.dart';
import '../../../library/domain/fixtures.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-031';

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

/// Sample albums by id number, with their sample sleeve.
final Map<int, (Album, String)> _albums = {
  for (final (n, title, artist, sleeve) in const [
    (1, 'Low Tide Radio', 'Mira Solanke', 'lowtide'),
    (2, 'Second Summer', 'Brass Monsoon', 'summer'),
    (3, 'Night Bus to Nowhere', 'Juno Varela', 'nightbus'),
    (4, 'Kitchen Dancing', 'Asha & The Offbeats', 'kitchen'),
    (5, 'Paper Lanterns', 'The Slow Tuesdays', 'lanterns'),
    (6, 'Velvet Static', 'Riya Fontaine', 'velvet'),
    (7, 'Small Hours', 'Okonkwo Bell', 'smallhours'),
    (8, 'Tin Roof Rain', 'Little Ember Choir', 'tinroof'),
    (9, 'Marine Drive, 2 a.m.', 'Kavya Meridian', 'marine'),
  ])
    n: (
      Album(
        id: MediaId.mediaStore(n),
        title: title,
        artist: artist,
        artistId: MediaId.mediaStore(100 + n),
        trackCount: 10,
      ),
      sleeve,
    ),
};

Album _album(int n) => _albums[n]!.$1;

/// A track of album [n] with the artboard's title and artist.
Track _track(int n, String title) => sampleTrack().copyWith(
  id: MediaId.mediaStore(1000 + n),
  title: title,
  artist: _album(n).artist,
  albumId: _album(n).id,
  album: _album(n).title,
);

final DateTime _at = DateTime.utc(2026, 12, 1, 20);

final HomeContent _content = HomeContent(
  jumpBackIn: [
    HomeAlbumTile(_album(1), _at),
    HomeLikedSongsTile(_at),
    HomeAlbumTile(_album(2), _at),
    HomeAlbumTile(_album(3), _at),
    HomeAlbumTile(_album(4), _at),
  ],
  recentlyAdded: [_album(6), _album(7), _album(8)],
  recentlyPlayed: [
    _track(9, 'Marine Drive, 2 a.m.'),
    _track(6, 'Velvet Static'),
  ],
);

DailyMix _mix(String id, DailyMixKind kind, List<String> artists) =>
    DailyMix(id: id, kind: kind, tracks: const [], leadArtists: artists);

final List<DailyMix> _mixes = [
  _mix('genre:indie', const GenreMixKind('Indie'), [
    'Mira Solanke',
    'Juno Varela',
    'Riya Fontaine',
  ]),
  _mix('genre:folk', const GenreMixKind('Folk'), [
    'Little Ember Choir',
    'Okonkwo Bell',
  ]),
  _mix('library:1', const LibraryMixKind(1), [
    'Kavya Meridian',
    'Brass Monsoon',
    'The Slow Tuesdays',
  ]),
];

ImageProvider? _artworkOf(MediaId albumId, {bool large = false}) {
  for (final (album, sleeve) in _albums.values) {
    if (album.id == albumId) return SampleSleeve(sleeve);
  }
  return null;
}

/// The phone: Home under the fade and the dock, placed as the Studio shell
/// places them (`DockedShellFrame`); the artboard's dock sits 12 px from
/// the sides and 22 px from the bottom.
class _Phone extends StatelessWidget {
  const _Phone();

  @override
  Widget build(BuildContext context) {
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
            Positioned.fill(
              child: StudioHomeView(
                greeting: HomeGreeting.evening,
                content: _content,
                moods: HomeMood.values,
                mixes: _mixes,
                week: const ListeningSummary(
                  Duration(hours: 6, minutes: 12),
                  'Mira Solanke',
                ),
                artworkOf: _artworkOf,
                onHistory: () {},
                onSettings: () {},
                onMood: (_) {},
                onOpenAlbum: (_) {},
                onOpenLikedSongs: () {},
                onOpenMix: (_) {},
                onSeeAllNew: () {},
                onStats: () {},
                onPlayTrack: (_) {},
                onTrackOptions: (_) {},
                onFindMusic: () {},
                onScan: () {},
                onRetry: () {},
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: OffbeatFade(height: OffbeatFade.studioHeight),
            ),
            Positioned(
              left: StudioDock.sideMargin,
              right: StudioDock.sideMargin,
              bottom: StudioDock.bottomMargin,
              child: StudioDock(
                currentTab: ShellTab.home,
                onTabSelected: (_) {},
                track: const DockTrack(
                  title: 'Salt in the Wiring',
                  artist: 'Mira Solanke',
                  artwork: SampleSleeve('lowtide'),
                ),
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

  for (final (artboard, dark, scrolled) in const [
    ('B-S10-Home', true, false),
    ('B-S76a-LightHome', false, false),
    // The lower half of the same screen (the artboard scrolls): the stats
    // teaser and "Recently played".
    ('B-S10-Home-scrolled', true, true),
  ]) {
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
          child: RepaintBoundary(key: key, child: const _Phone()),
        ),
        theme: accentTheme(dark: dark),
        size: _phone,
        disableAnimations: true,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      // The artboard's copy, in its order.
      expect(find.text('Good evening'), findsOneWidget);
      expect(find.text('For you'), findsOneWidget);
      expect(find.text('Liked songs'), findsOneWidget);
      expect(find.text('Daily mixes'), findsOneWidget);
      expect(find.text('New for you'), findsOneWidget);
      if (scrolled) {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(find.text('6 hr 12 min this week'), findsOneWidget);
        expect(find.text('Recently played'), findsOneWidget);
      }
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
