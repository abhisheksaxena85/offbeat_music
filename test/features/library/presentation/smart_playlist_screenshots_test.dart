// WI-047 session 2: comparison render of `B-S52-SmartPlaylist`: the real
// Studio view on the artboard's 390 × 844 phone (54 px status bar, 34 px
// bottom inset; above the dock's place, as the artboard draws no dock)
// with the artboard's form: "Rainy evenings", All, "Genre is Indie",
// "Added within 6 months", "Plays fewer than 5", "Up to 50 songs",
// "Newest first", "38 songs match" and its first three songs ("Tin Roof
// Rain", "Windowseat", "Loose Change", the sample sleeves; "Loose Change"
// has no `postcards` sleeve, `velvet` stands in), the accent theme and the
// bundled fonts. Written to docs/features/FEAT-002-flutter-app/screenshots/
// WI-047/ with --dart-define=WRITE_SCREENSHOTS=true.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/presentation/shared/smart_playlist_form.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_smart_playlist_view.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';
import '../domain/fixtures.dart';
import 'screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-047';

const double _bottomInset = 34;

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S52-SmartPlaylist', (tester) async {
    debugDisableShadows = false;
    final songs = [
      for (final (i, title, artist, seconds, sleeve) in const [
        (1, 'Tin Roof Rain', 'Little Ember Choir', 200, 'tinroof'),
        (2, 'Windowseat', 'Juno Varela', 179, 'nightbus'),
        (3, 'Loose Change', 'Cassette Uncle', 204, 'velvet'),
      ])
        sampleTrack().copyWith(
          id: MediaId.mediaStore(i),
          title: title,
          artist: artist,
          albumId: MediaId.mediaStore(100 + i),
          album: sleeve,
          duration: Duration(seconds: seconds),
        ),
    ];
    final sleeves = {for (final song in songs) song.albumId: song.album};
    final name = TextEditingController(text: 'Rainy evenings');
    addTearDown(name.dispose);
    void noop() {}
    void noopInt(int _) {}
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
                child: StudioSmartPlaylistView(
                  name: name,
                  form: SmartPlaylistViewData(
                    draft: SmartDraft(
                      conditions: const [
                        GenreCondition('Indie'),
                        AddedWithinCondition(6, PeriodUnit.months),
                        PlayCountCondition(CountComparison.fewerThan, 5),
                      ],
                      limit: 50,
                    ),
                    canSave: true,
                    matched: 38,
                    tracks: songs,
                  ),
                  artworkOf: (albumId, {large = false}) =>
                      SampleSleeve(sleeves[albumId]!),
                  actions: SmartPlaylistViewActions(
                    onClose: noop,
                    onSave: noop,
                    onNameChanged: noop,
                    onMatch: (_) {},
                    onField: noopInt,
                    onOperator: noopInt,
                    onValue: noopInt,
                    onRemove: noopInt,
                    onAddRule: noop,
                    onLimit: noop,
                    onSort: noop,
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
    for (final text in [
      'Smart playlist',
      'Save',
      'Name',
      'Include songs that match',
      'Genre',
      'Indie',
      'within',
      '6 months',
      'fewer than',
      'Add a rule',
      'Up to 50 songs',
      'Newest first',
      '38 songs match',
      'Updates as you listen',
      'Tin Roof Rain',
      '3:20',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }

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
      File('$_directory/B-S52-SmartPlaylist.png').writeAsBytesSync(png!);
    }
  });
}
