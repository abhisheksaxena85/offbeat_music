// WI-046 session 1: comparison render of `B-S54-TrackInfo`: the real
// Studio view on the artboard's 390 × 844 phone (54 px status bar, 34 px
// bottom inset; above the shell, so no dock) with the artboard's song
// written by the app's own formatting (FLAC, 24-bit / 96 kHz, 2,812 kbps,
// 3:42, 78.2 MB, 42 plays, last played today at 9:42 pm, added 2 March
// 2025), the Low Tide sleeve and accent theme, the bundled fonts. Written
// to docs/features/FEAT-002-flutter-app/screenshots/WI-046/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_info_controller.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_track_info_view.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';
import 'screenshot_support.dart';
import 'shared/track_info_controller_test.dart' show artboardTrack, l10n;

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-046';

const double _bottomInset = 34;

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await loadScreenshotFonts();
  });

  testWidgets('B-S54-TrackInfo', (tester) async {
    debugDisableShadows = false;
    final data = TrackInfoViewData.of(
      artboardTrack(),
      plays: 42,
      lastPlayed: DateTime(2026, 12, 2, 21, 42),
      today: DateTime(2026, 12, 2),
      l10n: l10n,
    );
    void noop() {}
    final key = GlobalKey();
    await pumpControl(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(
          key: key,
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: artboardPhone,
                padding: const EdgeInsets.only(
                  top: artboardStatusBar,
                  bottom: _bottomInset,
                ),
                viewPadding: const EdgeInsets.only(
                  top: artboardStatusBar,
                  bottom: _bottomInset,
                ),
              ),
              child: SizedBox.fromSize(
                size: artboardPhone,
                child: StudioTrackInfoView(
                  info: AsyncValue.data(data),
                  artwork: const SampleSleeve('lowtide'),
                  actions: TrackInfoActions(
                    onBack: noop,
                    onRetry: noop,
                    onEditTags: noop,
                  ),
                ),
              ),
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
    expect(find.text('Salt in the Wiring'), findsOneWidget);
    expect(find.text('FLAC, 24-bit / 96 kHz'), findsOneWidget);
    expect(find.text('2,812 kbps'), findsOneWidget);
    expect(find.text('78.2 MB'), findsOneWidget);
    expect(find.text('Today, 9:42 pm'), findsOneWidget);
    expect(find.text('2 March 2025'), findsOneWidget);

    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final png = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      try {
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        return bytes!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    });
    debugDisableShadows = true;
    expect(png, isNotEmpty);
    if (writeScreenshots) {
      Directory(_directory).createSync(recursive: true);
      File('$_directory/B-S54-TrackInfo.png').writeAsBytesSync(png!);
    }
  });
}
