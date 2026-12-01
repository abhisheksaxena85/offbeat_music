// WI-029 comparison screenshots of Studio's dock states board (artboard
// B-S31-Dock: 438 px wide, 36 px padding, each state's caption above its
// 366 px dock), rendered with the bundled fonts (Bricolage Grotesque,
// Lucide), the design's sample sleeves and the Low Tide accent of the
// artboards:
//
// - `B-S31-Dock-{dark,light}`: the artboard's three states in its order
//   and copy (playing, paused, nothing queued).
// - `B-S31-Dock-track-changed-{dark,light}`: the track-changed state, which
//   the artboard does not draw (owner decision 2026-12-01: "Now playing" in
//   place of the artist for a moment).
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/app/shell/studio/screenshots_test.dart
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
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-029';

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

/// One state of the board: its caption, then the dock at the artboard's
/// 366 px.
class _State extends StatelessWidget {
  const _State(this.caption, this.dock);

  final String caption;
  final Widget dock;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<OffbeatColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(caption, style: OffbeatType.label.copyWith(color: t.text2)),
        const SizedBox(height: 10),
        SizedBox(width: 366, child: dock),
      ],
    );
  }
}

const _salt = DockTrack(
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artwork: SampleSleeve('lowtide'),
);

const _nightBus = DockTrack(
  title: 'Night Bus to Nowhere',
  artist: 'Juno Varela',
  artwork: SampleSleeve('nightbus'),
);

StudioDock _dock(
  ShellTab tab, {
  DockTrack? track = _salt,
  bool playing = true,
  bool title = false,
  double progress = 0.38,
}) => StudioDock(
  currentTab: tab,
  onTabSelected: (_) {},
  track: track,
  playing: playing,
  progress: progress,
  showTrackTitle: title,
  onOpenPlayer: () {},
  onPlayPause: () {},
  onPrevious: () {},
  onNext: () {},
);

Future<void> _board(
  WidgetTester tester, {
  required String file,
  required bool dark,
  required List<_State> states,
  double height = 560,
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
        child: Builder(
          builder: (context) => ColoredBox(
            color: Theme.of(context).extension<OffbeatColors>()!.bg,
            child: SizedBox(
              // The artboard is 500 high; its three rows need 522 (it
              // overflows by 22 px, which CSS does not show).
              width: 438,
              child: Padding(
                padding: const EdgeInsets.all(36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 28,
                  children: states,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    theme: accentTheme(dark: dark),
    size: Size(438, height),
    disableAnimations: true,
  );
  expect(tester.takeException(), isNull);
  final png = await _png(tester, key);
  debugDisableShadows = true;
  expect(png, isNotEmpty);
  if (_write) {
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$file.png').writeAsBytesSync(png);
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final MapEntry(key: name, value: dark) in {
    'dark': true,
    'light': false,
  }.entries) {
    testWidgets('B-S31-Dock ($name)', (tester) async {
      await _board(
        tester,
        file: 'B-S31-Dock-$name',
        dark: dark,
        states: [
          _State('Playing', _dock(ShellTab.home)),
          _State('Paused', _dock(ShellTab.library, playing: false)),
          _State(
            'Nothing queued: navigation only',
            _dock(ShellTab.studio, track: null),
          ),
        ],
      );
    });

    testWidgets('B-S31-Dock, track changed ($name)', (tester) async {
      await _board(
        tester,
        file: 'B-S31-Dock-track-changed-$name',
        dark: dark,
        // 36 + caption 16 + 10 + dock 126 + 36.
        height: 224,
        states: [
          _State(
            'Track changed: "Now playing" shows for a moment',
            _dock(
              ShellTab.search,
              track: _nightBus,
              title: true,
              progress: 0.02,
            ),
          ),
        ],
      );
    });
  }
}
