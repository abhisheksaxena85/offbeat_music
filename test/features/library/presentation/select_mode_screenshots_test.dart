// WI-046 session 3: comparison render of `B-S75-SelectMode`: the real
// Studio view on the artboard's 390 × 844 phone (54 px status bar, 34 px
// bottom inset; above the shell, so the bulk bar where the dock was) with
// the artboard's list ("Monday, gently": eight songs, the 1st, 3rd and 4th
// selected, 11 min 38 s), the sample sleeves, the accent theme and the
// bundled fonts. Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-046/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/presentation/shared/select_mode.dart';
import 'package:offbeat_music/features/library/presentation/shared/select_parts.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_select_view.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';
import '../domain/fixtures.dart';
import 'screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-046';

const double _bottomInset = 34;

/// The artboard's songs: title, artist, sleeve, length. The sample set
/// has no "sunlight" or "postcards" sleeve: "summer" and "kitchen" stand
/// in.
const _songs = [
  ('Salt in the Wiring', 'Mira Solanke', 'lowtide', 222),
  ('Tin Roof Rain', 'Little Ember Choir', 'tinroof', 200),
  ('Borrowed Sunlight', 'Halden Reyes', 'summer', 284),
  ('Chai at Midnight', 'Kavya Meridian', 'marine', 192),
  ('Velvet Static', 'Riya Fontaine', 'velvet', 235),
  ('Windowseat', 'Juno Varela', 'nightbus', 179),
  ('Small Hours', 'Okonkwo Bell', 'smallhours', 278),
  ('Loose Change', 'Cassette Uncle', 'kitchen', 204),
];

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S75-SelectMode', (tester) async {
    debugDisableShadows = false;
    final items = [
      for (final (i, (title, artist, _, seconds)) in _songs.indexed)
        SelectItem(
          key: 'entry:$i',
          track: sampleTrack().copyWith(
            id: MediaId.mediaStore(100 + i),
            title: title,
            artist: artist,
            albumId: MediaId.mediaStore(200 + i),
            duration: Duration(seconds: seconds),
          ),
        ),
    ];
    final sleeves = {
      for (final (i, (_, _, sleeve, _)) in _songs.indexed)
        MediaId.mediaStore(200 + i): SampleSleeve(sleeve),
    };
    final selection = const SongSelection()
        .toggle('entry:0')
        .toggle('entry:2')
        .toggle('entry:3');
    void noop() {}
    final data = SelectModeData(
      title: 'Monday, gently',
      items: items,
      selection: selection,
      actions: [
        SelectBarAction(
          icon: OffbeatIcons.circlePlus,
          label: 'Add to playlist',
          isLink: true,
          onPressed: noop,
        ),
        SelectBarAction(
          icon: OffbeatIcons.listStart,
          label: 'Play next',
          onPressed: noop,
        ),
        SelectBarAction(
          icon: OffbeatIcons.listPlus,
          label: 'Add to queue',
          onPressed: noop,
        ),
        SelectBarAction(
          icon: OffbeatIcons.heart,
          label: 'Like',
          onPressed: noop,
        ),
      ],
      onLeave: noop,
      onToggle: (_) {},
      onSelectAll: noop,
      artworkOf: (id, {large = false}) => sleeves[id],
    );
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
                child: StudioSelectView(data: data),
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
    expect(find.text('3 selected'), findsOneWidget);
    expect(find.text('Monday, gently'), findsOneWidget);
    expect(find.text('11 min 38 s selected'), findsOneWidget);
    expect(find.text('Select all'), findsOneWidget);
    expect(find.text('Loose Change'), findsOneWidget);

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
      File('$_directory/B-S75-SelectMode.png').writeAsBytesSync(png!);
    }
  });
}
