// WI-017: switch, switch row and navigation row (`kit.js` `K.switchRow`,
// `K.navRow`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'harness.dart';

void main() {
  group('OffbeatSwitchTrack', () {
    for (final (name, theme, tokens) in [
      ('dark', OffbeatTheme.dark, OffbeatColors.dark),
      ('light', OffbeatTheme.light, OffbeatColors.light),
    ]) {
      testWidgets('$name: 52 × 32; on = primary fill, off = surface-3', (
        tester,
      ) async {
        Future<(Color?, Color?, Alignment?)> look(bool value) async {
          await pumpControl(
            tester,
            Center(child: OffbeatSwitchTrack(value: value)),
            theme: theme,
          );
          await tester.pumpAndSettle();
          final containers = tester
              .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
              .toList();
          final align = tester.widget<AnimatedAlign>(
            find.byType(AnimatedAlign),
          );
          return (
            decorationColor(containers[0].decoration),
            decorationColor(containers[1].decoration),
            align.alignment as Alignment,
          );
        }

        final on = await look(true);
        expect(
          tester.getSize(find.byType(OffbeatSwitchTrack)),
          const Size(52, 32),
        );
        // Dark: the accent with an ink thumb. Light: Ink with a Bone thumb
        // (the primary fill, owner decision 2026-11-30), not accentFill.
        expect(on.$1, name == 'dark' ? tokens.accentFill : tokens.text1);
        expect(on.$2, name == 'dark' ? tokens.onAccent : tokens.bg);
        expect(on.$3, Alignment.centerRight);
        final off = await look(false);
        expect(off.$1, tokens.surface3);
        expect(off.$2, tokens.text2);
        expect(off.$3, Alignment.centerLeft);
      });
    }

    testWidgets('slides over 120 ms; with reduce motion it fades instead', (
      tester,
    ) async {
      await pumpControl(
        tester,
        const Center(child: OffbeatSwitchTrack(value: true)),
        theme: OffbeatTheme.dark,
      );
      expect(find.byType(AnimatedAlign), findsOneWidget);
      expect(
        tester.widget<AnimatedAlign>(find.byType(AnimatedAlign)).duration,
        const Duration(milliseconds: 120),
      );
      expect(find.byType(AnimatedSwitcher), findsNothing);

      await pumpControl(
        tester,
        const Center(child: OffbeatSwitchTrack(value: true)),
        theme: OffbeatTheme.dark,
        disableAnimations: true,
      );
      expect(find.byType(AnimatedAlign), findsNothing);
      final fade = tester.widget<AnimatedSwitcher>(
        find.byType(AnimatedSwitcher),
      );
      expect(fade.duration, const Duration(milliseconds: 120));
    });
  });

  group('OffbeatSwitch', () {
    testWidgets('AC2: 60 × 48 target, named, toggles', (tester) async {
      final handle = tester.ensureSemantics();
      var value = false;
      await pumpControl(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Center(
            child: OffbeatSwitch(
              value: value,
              semanticLabel: 'Equalizer on',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      final hit = hitBoxOf(find.byType(OffbeatSwitch));
      expect(tester.getSize(hit), const Size(60, 48));
      // The track is drawn at the design's size.
      expect(
        tester.getSize(find.byType(OffbeatSwitchTrack)),
        OffbeatSwitchTrack.size,
      );
      expect(
        tester.getSemantics(hit),
        isSemantics(
          label: 'Equalizer on',
          hasToggledState: true,
          isToggled: false,
          isEnabled: true,
        ),
      );
      await tester.tap(hit);
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(
        tester.getSemantics(hit),
        isSemantics(hasToggledState: true, isToggled: true),
      );
      handle.dispose();
    });
  });

  group('OffbeatSwitchRow', () {
    testWidgets('label, sub-line, whole row toggles, 56 tall', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = <bool>[];
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatGroup(
              children: [
                OffbeatSwitchRow(
                  label: 'Gapless playback',
                  value: true,
                  onChanged: changes.add,
                ),
                OffbeatSwitchRow(
                  label: 'Fade out',
                  subtitle: 'Lowers the volume over the last 30 seconds',
                  value: false,
                  onChanged: changes.add,
                ),
              ],
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      const c = OffbeatColors.dark;
      final gapless = find.widgetWithText(OffbeatSwitchRow, 'Gapless playback');
      expect(tester.getSize(gapless).height, 56);
      expect(tester.getSize(gapless).width, 390 - 40);
      final label = tester.widget<Text>(find.text('Gapless playback')).style!;
      expect(label.fontSize, 16);
      expect(label.color, c.text1);
      final sub = tester
          .widget<Text>(find.text('Lowers the volume over the last 30 seconds'))
          .style!;
      expect(sub.fontSize, 13);
      expect(sub.fontWeight, FontWeight.w400);
      expect(sub.color, c.text2);
      // The track is right-aligned at 16 from the row edge.
      final track = find.descendant(
        of: gapless,
        matching: find.byType(OffbeatSwitchTrack),
      );
      expect(tester.getTopRight(track).dx, 390 - 20 - 16);

      // Tapping the label toggles too.
      await tester.tap(find.text('Fade out'));
      await tester.tap(find.text('Gapless playback'));
      expect(changes, [true, false]);

      expect(
        tester.getSemantics(hitBoxOf(gapless)),
        isSemantics(
          label: 'Gapless playback',
          hasToggledState: true,
          isToggled: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('AC3: pressed, focused and disabled', (tester) async {
      useKeyboardFocusHighlights();
      final node = FocusNode();
      addTearDown(node.dispose);
      final changes = <bool>[];
      Widget row({required bool enabled}) => Column(
        children: [
          OffbeatGroup(
            children: [
              OffbeatSwitchRow(
                label: 'Crossfade between songs',
                value: true,
                focusNode: node,
                onChanged: enabled ? changes.add : null,
              ),
            ],
          ),
        ],
      );
      await pumpControl(tester, row(enabled: true), theme: OffbeatTheme.light);
      final finder = find.byType(OffbeatSwitchRow);
      final gesture = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester
            .widget<AnimatedContainer>(
              find
                  .descendant(
                    of: finder,
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .decoration,
        BoxDecoration(color: OffbeatColors.light.surface3),
      );
      await gesture.up();
      await tester.pump();

      await activateWithKeyboard(tester, node);
      expect(focusRingVisible(tester, finder), isTrue);
      expect(changes, [false, false]);

      await pumpControl(tester, row(enabled: false), theme: OffbeatTheme.light);
      expect(isDimmed(tester, finder), isTrue);
      await tester.tap(finder, warnIfMissed: false);
      expect(changes, hasLength(2));
    });
  });

  group('OffbeatNavRow', () {
    testWidgets('icon, label, value and chevron; acts on tap', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatGroup(
              children: [
                OffbeatNavRow(
                  label: 'Appearance',
                  icon: OffbeatIcons.palette,
                  value: 'Dark',
                  onTap: () => taps++,
                ),
              ],
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      const c = OffbeatColors.dark;
      final row = find.byType(OffbeatNavRow);
      expect(tester.getSize(row).height, 56);
      final icons = tester
          .widgetList<OffbeatIcon>(find.byType(OffbeatIcon))
          .toList();
      expect(icons.first.icon, OffbeatIcons.palette);
      expect(icons.first.size, 22);
      expect(icons.first.color, c.text2);
      expect(icons.last.icon, OffbeatIcons.chevronRight);
      expect(icons.last.size, 20);
      expect(icons.last.color, c.text3);
      final value = tester.widget<Text>(find.text('Dark')).style!;
      expect(value.fontSize, 14);
      expect(value.color, c.text2);
      // Padding 16 left, 12 right.
      expect(tester.getTopLeft(find.byType(OffbeatIcon).first).dx, 20 + 16);
      expect(
        tester.getTopRight(find.byType(OffbeatIcon).last).dx,
        390 - 20 - 12,
      );
      expect(
        tester.getSemantics(hitBoxOf(row)),
        isSemantics(
          label: 'Appearance\nDark',
          isLink: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(row);
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('danger rows use the danger colour', (tester) async {
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatGroup(
              children: [
                OffbeatNavRow(
                  label: 'Delete playlist',
                  danger: true,
                  showChevron: false,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
        theme: OffbeatTheme.light,
      );
      expect(
        tester.widget<Text>(find.text('Delete playlist')).style!.color,
        OffbeatColors.light.danger,
      );
      expect(find.byIcon(OffbeatIcons.chevronRight), findsNothing);
    });

    testWidgets('without onTap it is plain information, not dimmed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        const Column(
          children: [
            OffbeatGroup(
              children: [
                OffbeatNavRow(label: 'Version', value: '1.0.0', onTap: null),
              ],
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      final row = find.byType(OffbeatNavRow);
      expect(find.byType(OffbeatPressable), findsNothing);
      expect(isDimmed(tester, row), isFalse);
      expect(find.byIcon(OffbeatIcons.chevronRight), findsNothing);
      expect(
        tester.getSemantics(find.text('Version')),
        isSemantics(label: 'Version\n1.0.0', isButton: false, isLink: false),
      );
      handle.dispose();
    });

    testWidgets('AC3: pressed, focused and disabled', (tester) async {
      useKeyboardFocusHighlights();
      final node = FocusNode();
      addTearDown(node.dispose);
      var taps = 0;
      Widget row({required bool enabled}) => Column(
        children: [
          OffbeatGroup(
            children: [
              OffbeatNavRow(
                label: 'Music folders',
                value: '2 folders',
                enabled: enabled,
                focusNode: node,
                onTap: () => taps++,
              ),
            ],
          ),
        ],
      );
      await pumpControl(tester, row(enabled: true), theme: OffbeatTheme.dark);
      final finder = find.byType(OffbeatNavRow);
      final gesture = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester
            .widget<AnimatedContainer>(
              find
                  .descendant(
                    of: finder,
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .decoration,
        BoxDecoration(color: OffbeatColors.dark.surface3),
      );
      await gesture.up();
      await tester.pump();

      await activateWithKeyboard(tester, node);
      expect(focusRingVisible(tester, finder), isTrue);
      expect(taps, 2);

      await pumpControl(tester, row(enabled: false), theme: OffbeatTheme.dark);
      expect(isDimmed(tester, finder), isTrue);
      await tester.tap(finder, warnIfMissed: false);
      expect(taps, 2);
    });

    testWidgets('a long value wraps within 45 % of the row at text scale 2', (
      tester,
    ) async {
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatGroup(
              children: [
                OffbeatNavRow(
                  label: 'Scan for new music',
                  value: 'Today, 6:40 pm',
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
        size: const Size(360, 640),
        textScale: 2,
      );
      final row = tester.getSize(find.byType(OffbeatNavRow));
      expect(row.height, greaterThan(56));
      final value = tester.getSize(find.text('Today, 6:40 pm'));
      expect(value.width, lessThanOrEqualTo((360 - 40 - 28) * 0.45 + 0.01));
    });
  });
}
