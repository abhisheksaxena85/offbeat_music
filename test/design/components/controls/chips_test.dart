// WI-017: chip and chip row (`kit.js` `K.chip`, `K.chips`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'harness.dart';

void main() {
  group('OffbeatChip', () {
    testWidgets('AC2: a 36 px pill inside a 44 px target', (tester) async {
      var taps = 0;
      await pumpControl(
        tester,
        Center(
          child: OffbeatChip(
            label: 'Albums',
            selected: false,
            onPressed: () => taps++,
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      final hit = hitBoxOf(find.byType(OffbeatChip));
      expect(tester.getSize(hit).height, 44);
      expect(tester.getSize(hit).width, greaterThanOrEqualTo(44));
      expect(tester.getSize(find.byType(AnimatedContainer)).height, 36);
      // 1 px inside the top edge of the target is outside the visible pill
      // and still hits.
      await tester.tapAt(tester.getTopLeft(hit) + const Offset(20, 1));
      expect(taps, 1);
    });

    testWidgets('padding, type and hairline follow kit.js', (tester) async {
      await pumpControl(
        tester,
        const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OffbeatChip(label: 'Albums', onPressed: null),
              OffbeatChip(
                label: 'Folders',
                icon: OffbeatIcons.folder,
                onPressed: null,
              ),
            ],
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      final containers = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .toList();
      expect(containers[0].padding, const EdgeInsets.symmetric(horizontal: 16));
      expect(containers[1].padding, const EdgeInsets.fromLTRB(12, 0, 14, 0));
      final shape =
          (containers[0].decoration! as ShapeDecoration).shape as StadiumBorder;
      expect(shape.side.color, OffbeatColors.dark.line);
      expect(tester.widget<Text>(find.text('Albums')).style!.fontSize, 13);
      expect(tester.widget<OffbeatIcon>(find.byType(OffbeatIcon)).size, 16);
    });

    for (final (name, theme, tokens) in [
      ('dark', OffbeatTheme.dark, OffbeatColors.dark),
      ('light', OffbeatTheme.light, OffbeatColors.light),
    ]) {
      testWidgets('AC3 / AC5 $name: selected is the accent fill', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpControl(
          tester,
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OffbeatChip(
                  label: 'Playlists',
                  selected: true,
                  onPressed: () {},
                ),
                OffbeatChip(label: 'Albums', selected: false, onPressed: () {}),
              ],
            ),
          ),
          theme: theme,
        );
        final on = find.widgetWithText(OffbeatChip, 'Playlists');
        final off = find.widgetWithText(OffbeatChip, 'Albums');
        expect(fillOf(tester, on), tokens.accentFill);
        expect(
          tester.widget<Text>(find.text('Playlists')).style!.color,
          tokens.onAccent,
        );
        expect(fillOf(tester, off), tokens.surface1);
        expect(
          tester.widget<Text>(find.text('Albums')).style!.color,
          tokens.text1,
        );
        expect(
          tester.getSemantics(hitBoxOf(on)),
          isSemantics(
            label: 'Playlists',
            isButton: true,
            hasSelectedState: true,
            isSelected: true,
          ),
        );
        expect(
          tester.getSemantics(hitBoxOf(off)),
          isSemantics(
            label: 'Albums',
            hasSelectedState: true,
            isSelected: false,
          ),
        );
        handle.dispose();
      });
    }

    testWidgets('a chip without a selected state is a link', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        Center(
          child: OffbeatChip(label: 'Focus', onPressed: () {}),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(
        tester.getSemantics(hitBoxOf(find.byType(OffbeatChip))),
        isSemantics(label: 'Focus', isLink: true, hasSelectedState: false),
      );
      handle.dispose();
    });

    testWidgets('AC3: pressed, focused and disabled', (tester) async {
      useKeyboardFocusHighlights();
      final node = FocusNode();
      addTearDown(node.dispose);
      var taps = 0;
      Widget chip({required bool enabled}) => Center(
        child: OffbeatChip(
          label: 'Songs',
          selected: false,
          focusNode: node,
          onPressed: enabled ? () => taps++ : null,
        ),
      );
      await pumpControl(tester, chip(enabled: true), theme: OffbeatTheme.dark);
      final finder = find.byType(OffbeatChip);
      final gesture = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 150));
      expect(fillOf(tester, finder), OffbeatColors.dark.surface3);
      await gesture.up();
      await tester.pump();
      expect(fillOf(tester, finder), OffbeatColors.dark.surface1);

      await activateWithKeyboard(tester, node);
      expect(focusRingVisible(tester, finder), isTrue);
      expect(taps, 2);

      await pumpControl(tester, chip(enabled: false), theme: OffbeatTheme.dark);
      expect(isDimmed(tester, finder), isTrue);
      await tester.tap(finder, warnIfMissed: false);
      expect(taps, 2);
    });
  });

  group('OffbeatChipRow', () {
    testWidgets('8 apart, 20 from the edge, scrolls sideways', (tester) async {
      await pumpControl(
        tester,
        OffbeatChipRow(
          chips: [
            for (final l in ['All', 'Pinned', 'Playlists', 'Albums', 'Artists'])
              OffbeatChip(label: l, selected: l == 'All', onPressed: () {}),
            OffbeatChip(label: 'Songs', selected: false, onPressed: () {}),
            OffbeatChip(label: 'Downloaded', selected: false, onPressed: () {}),
          ],
        ),
        theme: OffbeatTheme.dark,
        size: const Size(360, 640),
      );
      final first = tester.getTopLeft(find.widgetWithText(OffbeatChip, 'All'));
      expect(first.dx, 20);
      final a = tester.getTopRight(find.widgetWithText(OffbeatChip, 'All'));
      final b = tester.getTopLeft(find.widgetWithText(OffbeatChip, 'Pinned'));
      expect(b.dx - a.dx, 8);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(
        tester
            .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
            .scrollDirection,
        Axis.horizontal,
      );
    });
  });
}
