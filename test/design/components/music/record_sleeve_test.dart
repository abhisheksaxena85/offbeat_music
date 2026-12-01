// WI-034: the Album header's sleeve over a record (`gen/s_shared.js`
// `albumBody`, S-20), `OffbeatRecordSleeve`.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../controls/harness.dart';
import 'support.dart';

Widget _sleeve({
  ImageProvider? image = const TestImage(Color(0xFF0F4C5C)),
  double sleeveSize = OffbeatRecordSleeve.simpleSleeveSize,
  double recordSize = OffbeatRecordSleeve.simpleRecordSize,
  double recordStart = OffbeatRecordSleeve.simpleRecordStart,
}) => Align(
  alignment: Alignment.topLeft,
  child: OffbeatRecordSleeve(
    image: image,
    sleeveSize: sleeveSize,
    recordSize: recordSize,
    recordStart: recordStart,
    semanticLabel: 'Album cover: Low Tide Radio',
  ),
);

Finder get _record => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is RecordPainter,
);

/// The colour at [at] of a picture of [painter] in a [size] box.
Future<Color> _pixelAt(
  WidgetTester tester,
  RecordPainter painter,
  Size size,
  Offset at,
) async {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  final bytes = await tester.runAsync(() async {
    final image = await picture.toImage(size.width.ceil(), size.height.ceil());
    try {
      return (await image.toByteData())!;
    } finally {
      image.dispose();
      picture.dispose();
    }
  });
  final offset = (at.dy.floor() * size.width.ceil() + at.dx.floor()) * 4;
  return Color.fromARGB(
    bytes!.getUint8(offset + 3),
    bytes.getUint8(offset),
    bytes.getUint8(offset + 1),
    bytes.getUint8(offset + 2),
  );
}

/// [expected], each channel within a few steps (anti-aliased edges).
Matcher _near(Color expected) => predicate<Color>(
  (c) =>
      (c.r - expected.r).abs() < 0.05 &&
      (c.g - expected.g).abs() < 0.05 &&
      (c.b - expected.b).abs() < 0.05 &&
      (c.a - expected.a).abs() < 0.05,
  'close to $expected',
);

void main() {
  for (final MapEntry(key: name, value: theme) in themes.entries) {
    testWidgets('A-S20: a 200 px sleeve over a 184 px record 96 px in and 8 '
        'down, label in the accent fill ($name)', (tester) async {
      await pumpControl(tester, _sleeve(), theme: theme);
      final box = find.byType(OffbeatRecordSleeve);
      expect(tester.getSize(box), const Size(280, 200));
      expect(tester.getSize(find.byType(OffbeatArtwork)), const Size(200, 200));
      expect(tester.getTopLeft(find.byType(OffbeatArtwork)), Offset.zero);
      expect(tester.getRect(_record), const Rect.fromLTWH(96, 8, 184, 184));
      final painter = tester.widget<CustomPaint>(_record).painter!;
      expect(
        (painter as RecordPainter).label,
        theme.extension<OffbeatColors>()!.accentFill,
      );
      // The sleeve is drawn over the record.
      final stack = tester.widget<Stack>(
        find.descendant(of: box, matching: find.byType(Stack)),
      );
      expect(stack.children.last, isA<PositionedDirectional>());
      expect(
        find.descendant(
          of: find.byWidget(stack.children.last),
          matching: find.byType(OffbeatArtwork),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('B-S20: a 168 px sleeve over a 152 px record 78 px in', (
    tester,
  ) async {
    await pumpControl(
      tester,
      _sleeve(
        sleeveSize: OffbeatRecordSleeve.studioSleeveSize,
        recordSize: OffbeatRecordSleeve.studioRecordSize,
        recordStart: OffbeatRecordSleeve.studioRecordStart,
      ),
      theme: accentTheme(),
    );
    expect(
      tester.getSize(find.byType(OffbeatRecordSleeve)),
      const Size(230, 168),
    );
    expect(tester.getRect(_record), const Rect.fromLTWH(78, 8, 152, 152));
  });

  testWidgets('the sleeve casts the design\'s shadow: 10 px to the right, '
      '24 blur, black at 35 %, with the sleeve\'s 10 px corners', (
    tester,
  ) async {
    await pumpControl(tester, _sleeve(), theme: accentTheme());
    final deco =
        tester
                .widget<DecoratedBox>(
                  find
                      .ancestor(
                        of: find.byType(OffbeatArtwork),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(deco.boxShadow, [OffbeatRecordSleeve.sleeveShadow]);
    expect(OffbeatRecordSleeve.sleeveShadow.offset, const Offset(10, 0));
    expect(OffbeatRecordSleeve.sleeveShadow.blurRadius, 24);
    expect(OffbeatRecordSleeve.sleeveShadow.color.a, closeTo(0.35, 0.002));
    expect(deco.borderRadius, BorderRadius.circular(10));
  });

  testWidgets('the cover is read by its label; the record is not read', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpControl(tester, _sleeve(), theme: accentTheme());
    expect(find.bySemanticsLabel('Album cover: Low Tide Radio'), findsOne);
    expect(
      find.descendant(of: _record, matching: find.byType(Semantics)),
      findsNothing,
    );
    expect(
      find.ancestor(of: _record, matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
    semantics.dispose();
  });

  testWidgets('without artwork the sleeve shows the placeholder', (
    tester,
  ) async {
    await pumpControl(tester, _sleeve(image: null), theme: accentTheme());
    expect(find.byType(OffbeatArtwork), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the record: vinyl, a 1 px groove every 5 px, a label 17 % of '
      'the way to the corner', (tester) async {
    const label = Color(0xFFF2C9A0);
    const painter = RecordPainter(label: label);
    const size = Size.square(184);
    const centre = Offset(92, 92);
    // Label radius: 0.17 × √2 × 92 ≈ 22.1.
    expect(92 * OffbeatRecordSleeve.labelShare, closeTo(22.12, 0.01));
    expect(await _pixelAt(tester, painter, size, centre), _near(label));
    expect(
      await _pixelAt(tester, painter, size, centre + const Offset(20.5, 0)),
      _near(label),
    );
    // Past the label: the 1 px groove at 25–26 px, vinyl at 27–29 px.
    expect(
      await _pixelAt(tester, painter, size, centre + const Offset(25.5, 0)),
      _near(OffbeatRecordSleeve.grooveColour),
    );
    expect(
      await _pixelAt(tester, painter, size, centre + const Offset(28, 0)),
      _near(OffbeatRecordSleeve.recordColour),
    );
    expect(
      await _pixelAt(tester, painter, size, centre + const Offset(70.5, 0)),
      _near(OffbeatRecordSleeve.grooveColour),
    );
    // Outside the circle: nothing.
    expect((await _pixelAt(tester, painter, size, const Offset(2, 2))).a, 0);
  });
}
