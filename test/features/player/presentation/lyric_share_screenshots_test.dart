// WI-049: comparison renders of `B-S38-LyricShare`: the real view on the
// artboard's 390 × 844 phone (54 px status bar) with the artboard's sample
// content (`gen/s_studio.js` `share`): three lines of "Salt in the Wiring"
// by Mira Solanke, the Low Tide sleeve and accent, the bundled fonts; one
// render per style (the artboard's four), and the shared images themselves
// (3×) in each style (portrait) and in the square and wide formats.
//
// Always renders (and fails on layout errors). Writes the PNGs only when
// asked:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/player/presentation/lyric_share_screenshots_test.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyric_share_controller.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_lyric_share_view.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';
import '../../library/presentation/screenshot_support.dart'
    show
        artboardPhone,
        artboardStatusBar,
        loadScreenshotFonts,
        writeScreenshots;

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-049';

StudioLyricShareView _view(
  GlobalKey cardKey,
  LyricCardStyle style,
  LyricCardFormat format,
) => StudioLyricShareView(
  cardKey: cardKey,
  values: LyricShareValues(
    lines: const [
      'Salt in the wiring, rust in the tune',
      'We keep on dialling for the moon',
      'Low tide radio, play it slow',
    ],
    title: 'Salt in the Wiring',
    artist: 'Mira Solanke',
    image: const SampleSleeve('lowtide', pixels: 120),
    palette: lowTide,
    style: style,
    format: format,
  ),
  actions: LyricShareActions(
    onClose: () {},
    onShare: () {},
    onStyle: (_) {},
    onFormat: (_) {},
  ),
);

Future<Uint8List> _capture(RenderRepaintBoundary boundary, double ratio) async {
  final image = await boundary.toImage(pixelRatio: ratio);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

void _write(String name, Uint8List png) {
  if (!writeScreenshots) return;
  Directory(_directory).createSync(recursive: true);
  File('$_directory/$name.png').writeAsBytesSync(png);
}

/// Renders the screen in [style] and [format]; writes the phone at 2× as
/// [screen] and, when [card] is given, the shared image at 3× as [card].
Future<void> _render(
  WidgetTester tester,
  LyricCardStyle style,
  LyricCardFormat format, {
  String? screen,
  String? card,
}) async {
  debugDisableShadows = false;
  final phoneKey = GlobalKey();
  final cardKey = GlobalKey();
  await pumpControl(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: phoneKey,
        child: SizedBox.fromSize(
          size: artboardPhone,
          child: MediaQuery(
            data: const MediaQueryData(
              size: artboardPhone,
              padding: EdgeInsets.only(top: artboardStatusBar),
              disableAnimations: true,
            ),
            child: _view(cardKey, style, format),
          ),
        ),
      ),
    ),
    theme: accentTheme(),
    size: artboardPhone,
    disableAnimations: true,
  );
  await tester.pump();
  expect(tester.takeException(), isNull);
  expect(find.text('Share lines'), findsOneWidget);
  expect(find.text('Offbeat'), findsOneWidget);
  final phone =
      phoneKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final shot = (await tester.runAsync(() => _capture(phone, 2)))!;
  expect(shot, isNotEmpty);
  if (screen != null) _write(screen, shot);
  if (card != null) {
    final boundary =
        cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final png = (await tester.runAsync(() => LyricShare.render(boundary)))!;
    _write(card, png);
  }
  debugDisableShadows = true;
}

void main() {
  setUpAll(loadScreenshotFonts);

  for (final style in LyricCardStyle.values) {
    testWidgets('B-S38-LyricShare, ${style.name}', (tester) async {
      await _render(
        tester,
        style,
        LyricCardFormat.portrait,
        screen: style == LyricCardStyle.sleeve
            ? 'B-S38-LyricShare'
            : 'B-S38-LyricShare-${style.name}',
        card: 'card-${style.name}-portrait',
      );
    });
  }

  for (final format in [LyricCardFormat.square, LyricCardFormat.wide]) {
    testWidgets('B-S38-LyricShare, sleeve, ${format.name}', (tester) async {
      await _render(
        tester,
        LyricCardStyle.sleeve,
        format,
        screen: 'B-S38-LyricShare-${format.name}',
        card: 'card-sleeve-${format.name}',
      );
    });
  }
}
