// WI-034: the quality badge (`B-S20-Album`, "FLAC 24-bit"), OffbeatBadge.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

import '../music/support.dart';
import 'harness.dart';

Widget _badge() => const Align(
  alignment: Alignment.topLeft,
  child: OffbeatBadge('FLAC 24-bit'),
);

void main() {
  for (final MapEntry(key: name, value: theme) in themes.entries) {
    testWidgets('22 px pill, 1 px line border, micro text-2, 8 at the '
        'sides ($name)', (tester) async {
      await pumpControl(tester, _badge(), theme: theme);
      final c = theme.extension<OffbeatColors>()!;
      final box = find.byType(OffbeatBadge);
      expect(tester.getSize(box).height, 22);
      final text = tester.widget<Text>(find.text('FLAC 24-bit'));
      expect(text.style?.fontSize, OffbeatType.micro.fontSize);
      expect(text.style?.fontWeight, OffbeatType.micro.fontWeight);
      expect(text.style?.color, c.text2);
      // `box-sizing: border-box`: the border sits outside the 8 px.
      expect(
        tester.getSize(box).width,
        tester.getSize(find.text('FLAC 24-bit')).width + 2 * 8 + 2 * 1,
      );
      final deco =
          tester
                  .widget<Container>(
                    find.descendant(of: box, matching: find.byType(Container)),
                  )
                  .decoration!
              as ShapeDecoration;
      final shape = deco.shape as StadiumBorder;
      expect(shape.side.color, c.line);
      expect(shape.side.width, 1);
      expect(deco.color, isNull);
    });
  }

  testWidgets('read as its text; grows with large text', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpControl(tester, _badge(), theme: accentTheme(), textScale: 2);
    expect(find.bySemanticsLabel('FLAC 24-bit'), findsOne);
    expect(
      tester.getSize(find.byType(OffbeatBadge)).height,
      greaterThanOrEqualTo(22),
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
