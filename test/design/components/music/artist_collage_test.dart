// WI-034: the artist picture made of album sleeves (S-22, no artist
// photos), OffbeatArtistCollage.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';

import '../controls/harness.dart';
import 'support.dart';

const _colours = [
  Color(0xFF0F4C5C),
  Color(0xFFE4572E),
  Color(0xFF2B3FD6),
  Color(0xFFE3A72F),
  Color(0xFF1F5B3A),
];

Widget _collage(List<ImageProvider?> sleeves, {String? label}) => Align(
  alignment: Alignment.topLeft,
  child: OffbeatArtistCollage(
    sleeves: sleeves,
    size: 120,
    semanticLabel: label,
  ),
);

void main() {
  testWidgets('four or more sleeves: the first four as a 2 × 2 grid of '
      '60 px square cells in a circle', (tester) async {
    await pumpControl(
      tester,
      _collage([for (final c in _colours) TestImage(c)]),
      theme: accentTheme(),
    );
    final box = find.byType(OffbeatArtistCollage);
    expect(tester.getSize(box), const Size(120, 120));
    expect(find.descendant(of: box, matching: find.byType(ClipOval)), findsOne);
    final images = tester.widgetList<Image>(
      find.descendant(of: box, matching: find.byType(Image)),
    );
    expect(images, hasLength(4));
    for (final image in images) {
      expect((image.width, image.height), (60.0, 60.0));
    }
    expect(tester.getTopLeft(find.byType(Image).at(3)), const Offset(60, 60));
    expect(find.byType(OffbeatArtwork), findsNothing);
  });

  for (final count in [1, 3]) {
    testWidgets('$count sleeve(s): the first fills the circle', (tester) async {
      await pumpControl(
        tester,
        _collage([for (final c in _colours.take(count)) TestImage(c)]),
        theme: accentTheme(),
      );
      final artwork = tester.widget<OffbeatArtwork>(
        find.byType(OffbeatArtwork),
      );
      expect(artwork.shape, OffbeatArtworkShape.circle);
      expect(artwork.size, 120);
      expect(artwork.image, TestImage(_colours.first));
    });
  }

  testWidgets('no sleeves: the artist placeholder', (tester) async {
    await pumpControl(tester, _collage(const []), theme: accentTheme());
    final artwork = tester.widget<OffbeatArtwork>(find.byType(OffbeatArtwork));
    expect(artwork.image, isNull);
    expect(artwork.shape, OffbeatArtworkShape.circle);
  });

  testWidgets('a missing sleeve leaves its cell surface-3', (tester) async {
    await pumpControl(
      tester,
      _collage([null, ..._colours.take(3).map(TestImage.new)]),
      theme: accentTheme(),
    );
    expect(find.byType(Image), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('read as the label when given, else not at all', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpControl(
      tester,
      _collage([for (final c in _colours) TestImage(c)], label: 'Mira Solanke'),
      theme: accentTheme(),
    );
    expect(find.bySemanticsLabel('Mira Solanke'), findsOne);
    await pumpControl(
      tester,
      _collage([for (final c in _colours) TestImage(c)]),
      theme: accentTheme(),
    );
    expect(
      find.descendant(
        of: find.byType(OffbeatArtistCollage),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
    semantics.dispose();
  });
}
