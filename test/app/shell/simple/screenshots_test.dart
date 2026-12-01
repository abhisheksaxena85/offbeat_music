// WI-028 comparison screenshots of the dock states board (artboard
// A-S31-Dock: 430 px wide, 36 px padding, each state's caption above its
// dock), rendered with the bundled fonts (Bricolage Grotesque, Lucide), the
// design's sample sleeves and the Low Tide accent of the artboards:
// `A-S31-Dock-{dark,light}`, the four states in the artboard's order and
// copy (playing, paused, track changed, nothing queued).
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/app/shell/simple/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/shared/dock_playback.dart';
import 'package:offbeat_music/app/shells/simple/simple_dock.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-028';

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
/// 358 px.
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
        SizedBox(width: 358, child: dock),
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

SimpleDock _dock(
  ShellTab tab, {
  DockTrack? track = _salt,
  bool playing = true,
  bool title = false,
  double progress = 0.38,
}) => SimpleDock(
  currentTab: tab,
  onTabSelected: (_) {},
  track: track,
  playing: playing,
  progress: progress,
  showTrackTitle: title,
  onOpenPlayer: () {},
  onPlayPause: () {},
);

void main() {
  setUpAll(_loadFonts);

  for (final MapEntry(key: name, value: dark) in {
    'dark': true,
    'light': false,
  }.entries) {
    testWidgets('A-S31-Dock ($name)', (tester) async {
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
            child: Builder(
              builder: (context) => ColoredBox(
                color: Theme.of(context).extension<OffbeatColors>()!.bg,
                child: SizedBox(
                  // The artboard is 520 high; its four rows need 524 (it
                  // overflows by 4 px, which CSS does not show).
                  width: 430,
                  child: Padding(
                    padding: const EdgeInsets.all(36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 28,
                      children: [
                        _State(
                          'Playing: the sleeve turns and the ring fills',
                          _dock(ShellTab.home),
                        ),
                        _State(
                          'Paused: the sleeve stops and the button squares off',
                          _dock(ShellTab.home, playing: false),
                        ),
                        _State(
                          'Track changed: the title shows for a moment',
                          _dock(
                            ShellTab.search,
                            track: _nightBus,
                            title: true,
                            progress: 0.02,
                          ),
                        ),
                        _State(
                          'Nothing queued: navigation only',
                          _dock(ShellTab.library, track: null),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        theme: accentTheme(dark: dark),
        size: const Size(430, 560),
        disableAnimations: true,
      );
      expect(tester.takeException(), isNull);
      final png = await _png(tester, key);
      debugDisableShadows = true;
      expect(png, isNotEmpty);
      if (_write) {
        Directory(_outDir).createSync(recursive: true);
        File('$_outDir/A-S31-Dock-$name.png').writeAsBytesSync(png);
      }
    });
  }
}
