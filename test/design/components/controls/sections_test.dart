// WI-017: section header, caption and grouped list (`kit.js` `K.head`,
// `K.caption`, `K.group`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'harness.dart';

void main() {
  group('OffbeatSectionHeader', () {
    testWidgets('title only: title type, margins 28 / 12', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [OffbeatSectionHeader(title: 'Made for you')],
        ),
        theme: OffbeatTheme.dark,
      );
      final style = tester.widget<Text>(find.text('Made for you')).style!;
      expect(style.fontSize, 20);
      expect(style.color, OffbeatColors.dark.text1);
      final header = find.byType(OffbeatSectionHeader);
      // 28 + 24 (title line) + 12.
      expect(tester.getSize(header).height, 64);
      expect(
        tester.getTopLeft(find.text('Made for you')),
        const Offset(20, 28),
      );
      expect(
        tester.getSemantics(find.text('Made for you')),
        isSemantics(label: 'Made for you', isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('with a link: same height and title position; 48 target', (
      tester,
    ) async {
      var taps = 0;
      await pumpControl(
        tester,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OffbeatSectionHeader(
              title: 'Daily mixes',
              linkLabel: 'See all',
              onLink: () => taps++,
              top: 20,
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
        size: const Size(390, 844),
      );
      final header = find.byType(OffbeatSectionHeader);
      expect(tester.getSize(header).height, 20 + 24 + 12);
      expect(tester.getTopLeft(find.text('Daily mixes')).dy, 20);
      final link = hitBoxOf(find.byType(OffbeatLinkButton));
      expect(tester.getSize(link).height, 48);
      expect(tester.getSize(link).width, greaterThanOrEqualTo(48));
      // The target is centred on the title line.
      expect(
        tester.getCenter(link).dy,
        tester.getCenter(find.text('Daily mixes')).dy,
      );
      // The link text ends 20 from the right edge (8 px padding + 12).
      expect(tester.getTopRight(find.text('See all')).dx, 390 - 20);
      await tester.tap(link);
      expect(taps, 1);
    });
  });

  group('OffbeatCaption', () {
    testWidgets('label type in text-2, indented 36, 24 above, 8 below', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        const Column(children: [OffbeatCaption('Playback')]),
        theme: OffbeatTheme.light,
      );
      final style = tester.widget<Text>(find.text('Playback')).style!;
      expect(style.fontSize, 13);
      expect(style.color, OffbeatColors.light.text2);
      expect(tester.getTopLeft(find.text('Playback')), const Offset(36, 24));
      expect(tester.getSize(find.byType(OffbeatCaption)).height, 24 + 16 + 8);
      expect(
        tester.getSemantics(find.text('Playback')),
        isSemantics(isHeader: true),
      );
      handle.dispose();
    });
  });

  group('OffbeatGroup', () {
    testWidgets('surface-1, card corners, inset 20, hairlines inset 16', (
      tester,
    ) async {
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatGroup(
              children: [
                OffbeatNavRow(label: 'Music folders', onTap: () {}),
                OffbeatNavRow(label: 'Scan for new music', onTap: () {}),
                const OffbeatNavRow(
                  label: 'Version',
                  value: '1.0.0',
                  onTap: null,
                ),
              ],
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      final group = find.byType(OffbeatGroup);
      final clip = tester.widget<ClipRRect>(
        find.descendant(of: group, matching: find.byType(ClipRRect)),
      );
      expect(clip.borderRadius, BorderRadius.circular(14));
      final fill = tester.widget<ColoredBox>(
        find.descendant(of: group, matching: find.byType(ColoredBox)).first,
      );
      expect(fill.color, OffbeatColors.dark.surface1);
      expect(tester.getTopLeft(find.byType(ClipRRect)).dx, 20);
      expect(tester.getSize(find.byType(ClipRRect)).width, 390 - 40);
      final hairlines = tester
          .widgetList<ColoredBox>(
            find.descendant(of: group, matching: find.byType(ColoredBox)),
          )
          .where((b) => b.color == OffbeatColors.dark.line);
      expect(hairlines, hasLength(2));
      final line = find
          .descendant(of: group, matching: find.byType(ColoredBox))
          .at(1);
      expect(tester.getSize(line), const Size(390 - 40 - 32, 1));
      expect(tester.getTopLeft(line).dx, 20 + 16);
    });
  });
}
