// WI-017: text field and top bar (`kit.js` `K.field`, `K.topBar`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'harness.dart';

ShapeDecoration _fieldDecoration(WidgetTester tester) =>
    tester
            .widget<AnimatedContainer>(
              find.descendant(
                of: find.byType(OffbeatTextField),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .decoration!
        as ShapeDecoration;

void main() {
  group('OffbeatTextField', () {
    testWidgets('52 tall, surface-1, input corners, search icon, margin 20', (
      tester,
    ) async {
      await pumpControl(
        tester,
        const Column(
          children: [
            OffbeatTextField(
              hintText: 'Songs, artists or a lyric',
              semanticLabel: 'Search',
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      const c = OffbeatColors.dark;
      final box = find.descendant(
        of: find.byType(OffbeatTextField),
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.getSize(box), const Size(390 - 40, 52));
      expect(tester.getTopLeft(box).dx, 20);
      final d = _fieldDecoration(tester);
      expect(d.color, c.surface1);
      final shape = d.shape as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(16));
      expect(shape.side.color, c.line);
      final icon = tester.widget<OffbeatIcon>(find.byType(OffbeatIcon));
      expect(icon.icon, OffbeatIcons.search);
      expect(icon.size, 20);
      expect(icon.color, c.text2);
      expect(find.text('Songs, artists or a lyric'), findsOneWidget);
    });

    testWidgets('the input fills the box: a tap near its top edge focuses '
        'it, and it meets the 48 × 48 tap-target guideline (WI-051 A1)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        const Column(
          children: [
            OffbeatTextField(
              hintText: 'Songs, artists or a lyric',
              semanticLabel: 'Search',
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      final box = tester.getRect(
        find.descendant(
          of: find.byType(OffbeatTextField),
          matching: find.byType(AnimatedContainer),
        ),
      );
      // The box inside its 1 px hairline.
      expect(tester.getSize(find.byType(TextField)).height, 50);
      expect(box.height, 52);
      await tester.tapAt(Offset(box.center.dx, box.top + 4));
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('typing calls onChanged; it is a named text field', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final typed = <String>[];
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatTextField(
              hintText: 'Songs, artists or a lyric',
              semanticLabel: 'Search',
              onChanged: typed.add,
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      await tester.enterText(find.byType(TextField), 'tide');
      expect(typed, ['tide']);
      expect(
        tester.getSemantics(find.byType(TextField)),
        // The name, then the placeholder, on the text field node itself.
        isSemantics(
          isTextField: true,
          label: 'Search\nSongs, artists or a lyric',
        ),
      );
      handle.dispose();
    });

    testWidgets('AC3: focused shows the accent outline', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatTextField(hintText: 'Find a playlist', focusNode: node),
          ],
        ),
        theme: OffbeatTheme.light,
      );
      final accent = Theme.of(tester.element(find.byType(OffbeatTextField)))
          .colorScheme
          .primary;
      expect(
        (_fieldDecoration(tester).shape as RoundedRectangleBorder).side.color,
        OffbeatColors.light.line,
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(node.hasFocus, isTrue);
      expect(
        (_fieldDecoration(tester).shape as RoundedRectangleBorder).side.color,
        accent,
      );
      node.unfocus();
      await tester.pump();
      expect(
        (_fieldDecoration(tester).shape as RoundedRectangleBorder).side.color,
        OffbeatColors.light.line,
      );
    });

    testWidgets('AC3: disabled is dimmed and takes no text', (tester) async {
      await pumpControl(
        tester,
        const Column(
          children: [OffbeatTextField(hintText: 'Search', enabled: false)],
        ),
        theme: OffbeatTheme.dark,
      );
      expect(isDimmed(tester, find.byType(OffbeatTextField)), isTrue);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('a trailing action reaches into the padding', (tester) async {
      var cleared = 0;
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatTextField(
              hintText: 'Songs, artists or a lyric',
              trailing: OffbeatIconButton(
                icon: OffbeatIcons.x,
                semanticLabel: 'Clear search',
                iconSize: 20,
                color: OffbeatColors.dark.text2,
                onPressed: () => cleared++,
              ),
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      final clear = find.byType(OffbeatIconButton);
      final circle = find.descendant(
        of: clear,
        matching: find.byType(AnimatedContainer),
      );
      // The 44 px circle sits as in the CSS (border-box): 16 padding +
      // 1 border - 12 = 5 from the field's edge; its 48 px target reaches
      // 2 px further.
      expect(tester.getTopRight(circle).dx, 390 - 20 - 5);
      expect(tester.getSize(circle), const Size(44, 44));
      expect(tester.getSize(hitBoxOf(clear)), const Size(48, 48));
      expect(tester.getTopRight(hitBoxOf(clear)).dx, 390 - 20 - 3);
      await tester.tap(clear);
      expect(cleared, 1);
    });
  });

  group('OffbeatTopBar', () {
    testWidgets('48 tall: Back, centred title, empty right slot', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var back = 0;
      await pumpControl(
        tester,
        Column(
          children: [OffbeatTopBar(onBack: () => back++, title: 'Equalizer')],
        ),
        theme: OffbeatTheme.dark,
      );
      final bar = find.byType(OffbeatTopBar);
      expect(tester.getSize(bar), const Size(390, 48));
      final backButton = find.byType(OffbeatIconButton);
      // The 44 px circle starts 8 from the edge, as drawn; its 48 px target
      // starts at 6.
      expect(
        tester
            .getTopLeft(
              find.descendant(
                of: backButton,
                matching: find.byType(AnimatedContainer),
              ),
            )
            .dx,
        8,
      );
      expect(tester.getTopLeft(hitBoxOf(backButton)).dx, 6);
      expect(tester.getSize(hitBoxOf(backButton)), const Size(48, 48));
      expect(
        tester.widget<OffbeatIconButton>(backButton).icon,
        OffbeatIcons.chevronLeft,
      );
      expect(
        tester.getSemantics(hitBoxOf(backButton)),
        isSemantics(label: 'Back', isButton: true),
      );
      // The title is centred on the bar because both slots are 48 wide.
      final title = find.text('Equalizer');
      expect(tester.getCenter(title).dx, closeTo(195, 0.01));
      final style = tester.widget<Text>(title).style!;
      expect(style.fontSize, 13);
      expect(style.color, OffbeatColors.dark.text1);
      expect(
        tester.getSemantics(title),
        isSemantics(label: 'Equalizer', isHeader: true),
      );
      await tester.tap(backButton);
      expect(back, 1);
      handle.dispose();
    });

    testWidgets('the right slot takes the mode switch', (tester) async {
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatTopBar(
              onBack: () {},
              trailing: OffbeatModeSwitch(isStudio: false, onChanged: (_) {}),
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      expect(tester.getSize(find.byType(OffbeatTopBar)).height, 48);
      expect(find.text('Simple'), findsOneWidget);
      // 8 (bar) + 12 (switch) from the right edge.
      final track = find
          .descendant(
            of: find.byType(OffbeatModeSwitch),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getTopRight(track).dx, 390 - 20);
    });

    testWidgets('a custom back label is read instead of "Back"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatTopBar(
              onBack: () {},
              backIcon: OffbeatIcons.chevronDown,
              backLabel: 'Close player',
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      expect(find.bySemanticsLabel('Close player'), findsOneWidget);
      expect(find.bySemanticsLabel('Back'), findsNothing);
      handle.dispose();
    });

    testWidgets('without onBack the left slot is empty', (tester) async {
      await pumpControl(
        tester,
        const Column(children: [OffbeatTopBar(title: 'Album')]),
        theme: OffbeatTheme.dark,
      );
      expect(find.byType(OffbeatIconButton), findsNothing);
      expect(tester.getCenter(find.text('Album')).dx, closeTo(195, 0.01));
    });
  });
}
