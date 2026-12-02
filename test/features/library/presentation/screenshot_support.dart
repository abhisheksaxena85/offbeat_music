// Shared by WI-034's comparison screenshots (Album, Artist): the
// artboard's 390 × 844 phone (54 px status bar) with the mode's fade and
// dock playing "Salt in the Wiring" on the Home tab, the bundled fonts,
// and the PNG capture (2× pixels, written only with WRITE_SCREENSHOTS).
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
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/typography.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';

const bool writeScreenshots = bool.fromEnvironment('WRITE_SCREENSHOTS');
const String screenshotDir =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-034';

/// The artboard's phone and its status bar.
const Size artboardPhone = Size(390, 844);
const double artboardStatusBar = 54;

Future<void> loadScreenshotFonts() async {
  await (FontLoader(OffbeatType.fontFamily)..addFont(
        rootBundle.load('assets/fonts/BricolageGrotesque-Variable.ttf'),
      ))
      .load();
  await (FontLoader('packages/flutter_lucide/lucide')..addFont(
        rootBundle.load('packages/flutter_lucide/lib/fonts/lucide.ttf'),
      ))
      .load();
}

const DockTrack _dockTrack = DockTrack(
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artwork: SampleSleeve('lowtide'),
);

/// [screen] in the artboard's phone under [mode]'s fade and dock; a
/// [sheet] (WI-035) covers them all, on the theme's scrim, at the bottom.
class ArtboardPhone extends StatelessWidget {
  const ArtboardPhone(
    this.mode,
    this.screen, {
    super.key,
    this.sheet,
    this.tab = ShellTab.home,
  });

  final AppMode mode;
  final Widget screen;
  final Widget? sheet;

  /// The dock's selected tab (WI-040: the Studio tab's artboard).
  final ShellTab tab;

  @override
  Widget build(BuildContext context) {
    final simple = mode == AppMode.simple;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: artboardPhone,
        padding: const EdgeInsets.only(top: artboardStatusBar),
        viewPadding: const EdgeInsets.only(top: artboardStatusBar),
      ),
      child: SizedBox.fromSize(
        size: artboardPhone,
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
                      currentTab: tab,
                      onTabSelected: (_) {},
                      track: _dockTrack,
                      playing: true,
                      progress: 0.38,
                      showTrackTitle: false,
                      onOpenPlayer: () {},
                      onPlayPause: () {},
                    )
                  : StudioDock(
                      currentTab: tab,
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
            if (sheet != null) ...[
              Positioned.fill(
                child: ColoredBox(
                  color: Theme.of(context).extension<OffbeatColors>()!.scrim,
                ),
              ),
              Positioned(left: 0, right: 0, bottom: 0, child: sheet!),
            ],
          ],
        ),
      ),
    );
  }
}

/// Renders [screen] as [artboard] in [mode]'s phone (Low Tide accent,
/// dark, reduce motion, shadows blurred as on a phone), checks it lays out,
/// and writes `<artboard>.png` to [directory] when asked.
Future<void> captureArtboard(
  WidgetTester tester,
  String artboard,
  AppMode mode,
  Widget screen, {
  void Function()? check,
  String directory = screenshotDir,
  Widget? sheet,
  ShellTab tab = ShellTab.home,
}) async {
  // flutter_test draws shadows without their blur by default; the
  // screenshot shows them as a phone does. Restored before the test ends
  // (the framework checks it).
  debugDisableShadows = false;
  final key = GlobalKey();
  await pumpControl(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: key,
        child: ArtboardPhone(mode, screen, sheet: sheet, tab: tab),
      ),
    ),
    theme: accentTheme(),
    size: artboardPhone,
    disableAnimations: true,
  );
  await tester.pump();
  expect(tester.takeException(), isNull);
  check?.call();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final png = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  debugDisableShadows = true;
  expect(png, isNotEmpty);
  if (writeScreenshots) {
    Directory(directory).createSync(recursive: true);
    File('$directory/$artboard.png').writeAsBytesSync(png!);
  }
}
