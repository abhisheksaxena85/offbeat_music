// WI-046 session 2: comparison render of `B-S53-TagEditor`: the real Studio
// view on the artboard's 390 × 844 phone (54 px status bar, 34 px bottom
// inset; above the shell, so no dock) with the artboard's song in the
// fields ("Chai at Midnight (demo)" by Kavya Meridian on "Marine Drive, 2
// a.m.", 2026, track 7), its file line written by the app's own formatting
// (28.4 MB), the marine sleeve, Save on (an edit made), the accent theme
// and the bundled fonts. Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-046/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/library/presentation/shared/tag_editor_controller.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_tag_editor_view.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';
import '../domain/fixtures.dart';
import 'screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-046';

const double _bottomInset = 34;

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S53-TagEditor', (tester) async {
    debugDisableShadows = false;
    final l10n = AppLocalizationsEn();
    final song = sampleTrack().copyWith(
      title: 'Chai at Midnight (demo)',
      artist: 'Kavya Meridian',
      album: 'Marine Drive, 2 a.m.',
      year: 2026,
      trackNumber: 7,
      fileName: 'chai-at-midnight-demo.flac',
      sizeBytes: 28400000,
    );
    final values = TagEditorValues.of(song);
    final fields = TagEditorFields()..fill(values);
    addTearDown(fields.dispose);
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
                child: StudioTagEditorView(
                  fields: fields,
                  form: TagEditorFormState(
                    hints: values,
                    artwork: const SampleSleeve('marine'),
                    ownArtwork: false,
                    canSave: true,
                    canReset: false,
                    fileLine: tagEditorFileLine(song, l10n),
                  ),
                  onClose: noop,
                  onSave: noop,
                  onChangeArtwork: noop,
                  onReset: noop,
                  onChanged: noop,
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
    expect(find.text('Edit tags'), findsOneWidget);
    expect(find.text('Taken from the album'), findsOneWidget);
    // The field and its hint (built hidden while the field has text).
    expect(find.text('Chai at Midnight (demo)'), findsWidgets);
    expect(find.text('chai-at-midnight-demo.flac, 28.4 MB'), findsOneWidget);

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
      File('$_directory/B-S53-TagEditor.png').writeAsBytesSync(png!);
    }
  });
}
