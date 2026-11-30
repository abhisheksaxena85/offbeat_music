// WI-017: pill button, icon button and text link (`kit.js` `K.pill`,
// `K.iconBtn`, the head / top-bar links). AC2 (targets, semantics; 48 px
// since the owner's decision of 2026-11-30, WI-018),
// AC3 (states) and AC5 (primary fill per theme).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/accent/animated_accent.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'harness.dart';

/// Fictional "Low Tide Radio" accent from the design's sample data.
const lowTide = AccentPalette(
  accentDark: Color(0xFFF2C9A0),
  accentLight: Color(0xFF7A4A12),
  glow: Color(0xFF0E2A30),
  dataTone: Color(0xFFC8925A),
  onAccent: Color(0xFF1B1505),
);

void main() {
  final themes = {'dark': OffbeatTheme.dark, 'light': OffbeatTheme.light};

  group('OffbeatPillButton', () {
    testWidgets('shows its label and icon, and acts on tap', (tester) async {
      var taps = 0;
      await pumpControl(
        tester,
        Center(
          child: OffbeatPillButton(
            label: 'Shuffle',
            icon: OffbeatIcons.shuffle,
            onPressed: () => taps++,
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(find.text('Shuffle'), findsOneWidget);
      expect(find.byIcon(OffbeatIcons.shuffle), findsOneWidget);
      await tester.tap(find.text('Shuffle'));
      expect(taps, 1);
    });

    testWidgets('is drawn 52 / 48 / 44 tall in a target of at least 48', (
      tester,
    ) async {
      for (final size in OffbeatPillSize.values) {
        await pumpControl(
          tester,
          Center(
            child: OffbeatPillButton(
              label: 'Play',
              size: size,
              onPressed: () {},
            ),
          ),
          theme: OffbeatTheme.dark,
        );
        // The same pill is pumped again with a new size: let it settle.
        await tester.pumpAndSettle();
        final box = tester.getSize(hitBoxOf(find.byType(OffbeatPillButton)));
        expect(box.height, size == OffbeatPillSize.small ? 48 : size.height);
        expect(box.width, greaterThanOrEqualTo(48));
        // The pill itself is drawn at the design's height.
        final pill = find.descendant(
          of: find.byType(AnimatedContainer),
          matching: find.byType(DecoratedBox),
        );
        expect(tester.getSize(pill).height, size.height, reason: size.name);
        expect(
          tester.getCenter(pill),
          tester.getCenter(hitBoxOf(find.byType(OffbeatPillButton))),
        );
        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect(
          (container.decoration! as ShapeDecoration).shape,
          isA<StadiumBorder>(),
        );
      }
    });

    testWidgets('padding and type follow kit.js', (tester) async {
      await pumpControl(
        tester,
        const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OffbeatPillButton(label: 'Continue', onPressed: null),
              OffbeatPillButton(
                label: 'Shuffle',
                icon: OffbeatIcons.shuffle,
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
      expect(containers[0].padding, const EdgeInsets.symmetric(horizontal: 26));
      expect(containers[1].padding, const EdgeInsets.fromLTRB(20, 0, 24, 0));
      final style = tester.widget<Text>(find.text('Continue')).style!;
      expect(style.fontSize, 16);
      expect(style.fontWeight, FontWeight.w600);
      final icon = tester.widget<OffbeatIcon>(find.byType(OffbeatIcon));
      expect(icon.size, 20);
    });

    for (final entry in themes.entries) {
      testWidgets('AC5 ${entry.key}: primary fill and label', (tester) async {
        await pumpControl(
          tester,
          const Center(
            child: OffbeatPillButton(
              label: 'Play',
              variant: OffbeatPillVariant.primary,
              onPressed: null,
            ),
          ),
          theme: entry.value,
        );
        final c = tokensAt(tester, find.byType(OffbeatPillButton));
        final label = tester.widget<Text>(find.text('Play')).style!.color;
        final fill = fillOf(tester, find.byType(OffbeatPillButton));
        if (entry.key == 'dark') {
          // The accent with on-accent ink.
          expect(fill, c.accentFill);
          expect(label, c.onAccent);
        } else {
          // Ink fill, Bone label; not the accent fill.
          expect(fill, OffbeatColors.light.text1);
          expect(label, OffbeatColors.light.bg);
          expect(fill, isNot(OffbeatColors.light.accentFill));
        }
      });
    }

    testWidgets('AC5: the dark primary fill follows the playing accent', (
      tester,
    ) async {
      await pumpControl(
        tester,
        Builder(
          builder: (context) => Theme(
            data: themeWithAccent(Theme.of(context), lowTide),
            child: const Center(
              child: OffbeatPillButton(
                label: 'Play',
                variant: OffbeatPillVariant.primary,
                onPressed: null,
              ),
            ),
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(
        fillOf(tester, find.byType(OffbeatPillButton)),
        lowTide.accentDark,
      );
    });

    testWidgets('secondary is surface-2, on a sheet surface-3', (tester) async {
      await pumpControl(
        tester,
        const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OffbeatPillButton(label: 'A', onPressed: null),
              OffbeatPillButton(
                label: 'B',
                variant: OffbeatPillVariant.secondaryOnSheet,
                onPressed: null,
              ),
            ],
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      const c = OffbeatColors.dark;
      final fills = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((a) => decorationColor(a.decoration))
          .toList();
      expect(fills, [c.surface2, c.surface3]);
      expect(tester.widget<Text>(find.text('A')).style!.color, c.text1);
    });

    testWidgets('AC3: pressed, focused and disabled are visible', (
      tester,
    ) async {
      useKeyboardFocusHighlights();
      final node = FocusNode();
      addTearDown(node.dispose);
      var taps = 0;
      Widget pill({required bool enabled}) => Center(
        child: OffbeatPillButton(
          label: 'Shuffle',
          focusNode: node,
          onPressed: enabled ? () => taps++ : null,
        ),
      );
      await pumpControl(tester, pill(enabled: true), theme: OffbeatTheme.dark);
      final finder = find.byType(OffbeatPillButton);
      const c = OffbeatColors.dark;

      // Pressed: surface-2 → surface-3 while the finger is down.
      expect(fillOf(tester, finder), c.surface2);
      final gesture = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 150));
      expect(fillOf(tester, finder), c.surface3);
      await gesture.up();
      await tester.pump();
      expect(fillOf(tester, finder), c.surface2);
      expect(taps, 1);

      // Focused: ring shows; Enter activates.
      expect(focusRingVisible(tester, finder), isFalse);
      await activateWithKeyboard(tester, node);
      expect(focusRingVisible(tester, finder), isTrue);
      expect(taps, 2);

      // Disabled: dimmed, no taps, no focus ring.
      await pumpControl(tester, pill(enabled: false), theme: OffbeatTheme.dark);
      expect(isDimmed(tester, finder), isTrue);
      await tester.tap(finder, warnIfMissed: false);
      expect(taps, 2);
      expect(focusRingVisible(tester, finder), isFalse);
    });

    testWidgets('AC3: pressing the primary pill darkens its fill', (
      tester,
    ) async {
      await pumpControl(
        tester,
        Center(
          child: OffbeatPillButton(
            label: 'Play',
            variant: OffbeatPillVariant.primary,
            onPressed: () {},
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      final finder = find.byType(OffbeatPillButton);
      const c = OffbeatColors.dark;
      final gesture = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        fillOf(tester, finder),
        ControlColors.pressedFill(c.accentFill, c.onAccent),
      );
      await gesture.up();
    });

    testWidgets('AC2: semantics are a button with its label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OffbeatPillButton(label: 'Shuffle', onPressed: () {}),
              const OffbeatPillButton(label: 'Save', onPressed: null),
              OffbeatPillButton(
                label: 'Find something to play',
                isLink: true,
                onPressed: () {},
              ),
            ],
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(
        tester.getSemantics(find.text('Shuffle')),
        isSemantics(
          label: 'Shuffle',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Save')),
        isSemantics(
          label: 'Save',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      expect(
        tester.getSemantics(find.text('Find something to play')),
        isSemantics(label: 'Find something to play', isLink: true),
      );
      handle.dispose();
    });

    testWidgets('fills an Expanded parent (kit.js flex:1)', (tester) async {
      await pumpControl(
        tester,
        Row(
          children: [
            Expanded(
              child: OffbeatPillButton(label: 'Cancel', onPressed: () {}),
            ),
            Expanded(
              child: OffbeatPillButton(
                label: 'Create',
                variant: OffbeatPillVariant.primary,
                onPressed: () {},
              ),
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
        size: const Size(400, 800),
      );
      final pill = find.byType(OffbeatPillButton).first;
      expect(tester.getSize(pill).width, 200);
      final visual = find.descendant(
        of: pill,
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.getSize(visual).width, 200);
    });
  });

  group('OffbeatIconButton', () {
    testWidgets('AC2: 48 × 48 target around a 44 px circle, label and tap', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpControl(
        tester,
        Center(
          child: OffbeatIconButton(
            icon: OffbeatIcons.ellipsis,
            semanticLabel: 'More',
            onPressed: () => taps++,
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      final hit = hitBoxOf(find.byType(OffbeatIconButton));
      expect(tester.getSize(hit), const Size(48, 48));
      expect(
        tester.getSize(find.byType(AnimatedContainer)),
        const Size(44, 44),
      );
      expect(
        tester.getSemantics(hit),
        isSemantics(
          label: 'More',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      // A corner of the target still hits.
      await tester.tapAt(tester.getTopLeft(hit) + const Offset(1, 1));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('AC2: a smaller circle keeps a 48 × 48 target', (tester) async {
      await pumpControl(
        tester,
        Center(
          child: OffbeatIconButton(
            icon: OffbeatIcons.x,
            semanticLabel: 'Clear search',
            size: 32,
            iconSize: 20,
            onPressed: () {},
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(
        tester.getSize(hitBoxOf(find.byType(OffbeatIconButton))),
        const Size(48, 48),
      );
      expect(
        tester.getSize(find.byType(AnimatedContainer)),
        const Size(32, 32),
      );
    });

    testWidgets('AC3: selected (liked) draws the filled heart', (tester) async {
      final handle = tester.ensureSemantics();
      Widget like(bool on) => Center(
        child: OffbeatIconButton(
          icon: OffbeatIcons.heart,
          semanticLabel: 'Like',
          selected: on,
          selectedColor: const Color(0xFFF2C9A0),
          onPressed: () {},
        ),
      );
      await pumpControl(tester, like(false), theme: OffbeatTheme.dark);
      var icon = tester.widget<OffbeatIcon>(find.byType(OffbeatIcon));
      expect(icon.filled, isFalse);
      expect(icon.color, OffbeatColors.dark.text1);
      expect(
        tester.getSemantics(hitBoxOf(find.byType(OffbeatIconButton))),
        isSemantics(label: 'Like', hasSelectedState: true),
      );

      await pumpControl(tester, like(true), theme: OffbeatTheme.dark);
      icon = tester.widget<OffbeatIcon>(find.byType(OffbeatIcon));
      expect(icon.filled, isTrue);
      expect(icon.color, const Color(0xFFF2C9A0));
      expect(
        tester.getSemantics(hitBoxOf(find.byType(OffbeatIconButton))),
        isSemantics(label: 'Like', hasSelectedState: true, isSelected: true),
      );
      handle.dispose();
    });

    testWidgets('AC3: selected without a filled shape shows surface-3', (
      tester,
    ) async {
      await pumpControl(
        tester,
        Center(
          child: OffbeatIconButton(
            icon: OffbeatIcons.repeat,
            semanticLabel: 'Repeat',
            selected: true,
            onPressed: () {},
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(
        fillOf(tester, find.byType(OffbeatIconButton)),
        OffbeatColors.dark.surface3,
      );
      expect(
        tester.widget<OffbeatIcon>(find.byType(OffbeatIcon)).filled,
        isFalse,
      );
    });

    testWidgets('AC3: pressed, focused and disabled', (tester) async {
      useKeyboardFocusHighlights();
      final node = FocusNode();
      addTearDown(node.dispose);
      var taps = 0;
      Widget button({required bool enabled}) => Center(
        child: OffbeatIconButton(
          icon: OffbeatIcons.ellipsis,
          semanticLabel: 'More',
          focusNode: node,
          onPressed: enabled ? () => taps++ : null,
        ),
      );
      await pumpControl(
        tester,
        button(enabled: true),
        theme: OffbeatTheme.light,
      );
      final finder = find.byType(OffbeatIconButton);
      expect(fillOf(tester, finder), Colors.transparent);
      final gesture = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 150));
      expect(fillOf(tester, finder), OffbeatColors.light.surface3);
      await gesture.up();
      await tester.pump();

      await activateWithKeyboard(tester, node);
      expect(focusRingVisible(tester, finder), isTrue);
      expect(taps, 2);

      await pumpControl(
        tester,
        button(enabled: false),
        theme: OffbeatTheme.light,
      );
      expect(isDimmed(tester, finder), isTrue);
      await tester.tap(finder, warnIfMissed: false);
      expect(taps, 2);
    });
  });

  group('OffbeatLinkButton', () {
    testWidgets('label type in text-2, 48 px target, acts on tap', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpControl(
        tester,
        Center(
          child: OffbeatLinkButton(
            label: 'See all',
            semanticLabel: 'See all daily mixes',
            onPressed: () => taps++,
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      final hit = hitBoxOf(find.byType(OffbeatLinkButton));
      expect(tester.getSize(hit).height, 48);
      expect(tester.getSize(hit).width, greaterThanOrEqualTo(48));
      // The pressed pill is drawn 44 tall, centred in the target.
      final pill = find.descendant(
        of: find.byType(AnimatedContainer),
        matching: find.byType(DecoratedBox),
      );
      expect(tester.getSize(pill).height, 44);
      final style = tester.widget<Text>(find.text('See all')).style!;
      expect(style.fontSize, 13);
      expect(style.color, OffbeatColors.dark.text2);
      expect(
        tester.getSemantics(hit),
        isSemantics(label: 'See all daily mixes', isButton: true),
      );
      await tester.tap(hit);
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('AC3: pressed shows surface-3 and text-1', (tester) async {
      await pumpControl(
        tester,
        Center(
          child: OffbeatLinkButton(label: 'Skip', onPressed: () {}),
        ),
        theme: OffbeatTheme.dark,
      );
      final finder = find.byType(OffbeatLinkButton);
      final gesture = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 150));
      expect(fillOf(tester, finder), OffbeatColors.dark.surface3);
      expect(
        tester.widget<Text>(find.text('Skip')).style!.color,
        OffbeatColors.dark.text1,
      );
      await gesture.up();
    });
  });
}
