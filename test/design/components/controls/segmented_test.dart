// WI-017: segmented control and the compact mode switch (`kit.js`
// `K.segment`, `K.modeSwitch`).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'harness.dart';

const _themes = [
  OffbeatSegment(ThemeMode.system, 'System'),
  OffbeatSegment(ThemeMode.dark, 'Dark'),
  OffbeatSegment(ThemeMode.light, 'Light'),
];

void main() {
  group('OffbeatSegmentedControl', () {
    Future<List<ThemeMode>> pumpTheme(
      WidgetTester tester, {
      ThemeMode selected = ThemeMode.dark,
      bool enabled = true,
      FocusNode? focusNode,
    }) async {
      final changes = <ThemeMode>[];
      await pumpControl(
        tester,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              OffbeatSegmentedControl<ThemeMode>(
                segments: _themes,
                selected: selected,
                semanticLabel: 'Theme',
                onChanged: enabled ? changes.add : null,
              ),
              if (focusNode != null)
                Focus(focusNode: focusNode, child: const SizedBox()),
            ],
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      return changes;
    }

    testWidgets('three equal options, 44 px pills in 48 px targets, on a '
        '52 px surface-3 track', (tester) async {
      await pumpTheme(tester);
      final control = find.byType(OffbeatSegmentedControl<ThemeMode>);
      // 4 + 44 + 4 as drawn; the targets reach 2 px into the padding.
      expect(tester.getSize(control), const Size(350, 52));
      final hits = find.descendant(
        of: control,
        matching: find.byType(OffbeatPressable),
      );
      expect(hits, findsNWidgets(3));
      final widths = [
        for (final e in hits.evaluate())
          tester.getSize(find.byWidget(e.widget)),
      ];
      for (final s in widths) {
        expect(s.height, 48);
        expect(s.width, closeTo((350 - 8 - 8) / 3, 0.01));
      }
      for (final e in hits.evaluate()) {
        final pill = find.descendant(
          of: find.byWidget(e.widget),
          matching: find.byType(DecoratedBox),
        );
        expect(tester.getSize(pill).height, 44);
      }
      final track = tester.widget<DecoratedBox>(
        find.descendant(of: control, matching: find.byType(DecoratedBox)).first,
      );
      expect(decorationColor(track.decoration), OffbeatColors.dark.surface3);
    });

    testWidgets('AC3: the selected option is surface-2 with text-1', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpTheme(tester);
      const c = OffbeatColors.dark;
      final dark = find.widgetWithText(OffbeatPressable, 'Dark');
      final light = find.widgetWithText(OffbeatPressable, 'Light');
      expect(fillOf(tester, dark), c.surface2);
      expect(tester.widget<Text>(find.text('Dark')).style!.color, c.text1);
      expect(fillOf(tester, light), Colors.transparent);
      expect(tester.widget<Text>(find.text('Light')).style!.color, c.text2);
      expect(
        tester.getSemantics(dark),
        isSemantics(
          label: 'Dark',
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(light),
        isSemantics(
          label: 'Light',
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a tap chooses another option; the chosen one does nothing', (
      tester,
    ) async {
      final changes = await pumpTheme(tester);
      await tester.tap(find.text('Light'));
      await tester.tap(find.text('Dark'));
      expect(changes, [ThemeMode.light]);
    });

    testWidgets('AC3: pressed, focused and disabled', (tester) async {
      useKeyboardFocusHighlights();
      final changes = await pumpTheme(tester);
      const c = OffbeatColors.dark;
      final light = find.widgetWithText(OffbeatPressable, 'Light');
      final gesture = await tester.startGesture(tester.getCenter(light));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        fillOf(tester, light),
        ControlColors.pressedFill(c.surface3, c.text1),
      );
      await gesture.up();
      await tester.pump();
      expect(changes, [ThemeMode.light]);

      // Keyboard: Tab to the first option, Enter chooses it.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final system = find.widgetWithText(OffbeatPressable, 'System');
      expect(focusRingVisible(tester, system), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(changes, [ThemeMode.light, ThemeMode.system]);

      final disabled = await pumpTheme(tester, enabled: false);
      expect(isDimmed(tester, light), isTrue);
      await tester.tap(find.text('Light'), warnIfMissed: false);
      expect(disabled, isEmpty);
    });
  });

  group('OffbeatModeSwitch', () {
    Future<List<bool>> pumpMode(
      WidgetTester tester, {
      bool isStudio = false,
    }) async {
      final changes = <bool>[];
      await pumpControl(
        tester,
        Align(
          alignment: Alignment.topRight,
          child: OffbeatModeSwitch(isStudio: isStudio, onChanged: changes.add),
        ),
        theme: OffbeatTheme.dark,
      );
      return changes;
    }

    testWidgets('"Mode", then Simple / Studio; 48 targets, 36 pills', (
      tester,
    ) async {
      await pumpMode(tester);
      const c = OffbeatColors.dark;
      expect(find.text('Mode'), findsOneWidget);
      expect(tester.widget<Text>(find.text('Mode')).style!.color, c.text2);
      for (final label in ['Simple', 'Studio']) {
        final hit = find.widgetWithText(OffbeatPressable, label);
        expect(tester.getSize(hit).height, 48, reason: label);
        expect(tester.getSize(hit).width, greaterThanOrEqualTo(48));
        final pill = find.descendant(
          of: hit,
          matching: find.byType(AnimatedContainer),
        );
        expect(tester.getSize(pill).height, 36, reason: label);
      }
      // The mode that is on is a surface-2 pill.
      expect(
        fillOf(tester, find.widgetWithText(OffbeatPressable, 'Simple')),
        c.surface2,
      );
      expect(
        fillOf(tester, find.widgetWithText(OffbeatPressable, 'Studio')),
        Colors.transparent,
      );
      // It ends 14 before the right edge of its parent (20 from the screen
      // edge with the top bar's 6), and the track is drawn 44 tall.
      final track = find
          .descendant(
            of: find.byType(OffbeatModeSwitch),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getTopRight(track).dx, 390 - 14);
      expect(tester.getSize(track).height, 44);
    });

    testWidgets('AC2: semantics name the mode that is on and the switch', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpMode(tester, isStudio: true);
      expect(
        tester.getSemantics(find.widgetWithText(OffbeatPressable, 'Studio')),
        isSemantics(label: 'Studio', isButton: true, isSelected: true),
      );
      expect(
        tester.getSemantics(find.widgetWithText(OffbeatPressable, 'Simple')),
        isSemantics(label: 'Switch to Simple mode', isButton: true),
      );
      expect(find.bySemanticsLabel('Mode'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('tapping the other mode switches; the current one does not', (
      tester,
    ) async {
      final changes = await pumpMode(tester);
      await tester.tap(find.text('Simple'));
      await tester.tap(find.text('Studio'));
      expect(changes, [true]);
    });

    testWidgets('AC3: pressing the other mode shows a pressed fill', (
      tester,
    ) async {
      await pumpMode(tester);
      const c = OffbeatColors.dark;
      final studio = find.widgetWithText(OffbeatPressable, 'Studio');
      final gesture = await tester.startGesture(tester.getCenter(studio));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        fillOf(tester, studio),
        ControlColors.pressedFill(c.surface3, c.text1),
      );
      await gesture.up();
    });
  });
}
