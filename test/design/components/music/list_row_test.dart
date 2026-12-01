// WI-018: list row and track row (`kit.js` `K.row`, `K.trackRow`): 60 / 52
// px by mode, current track in the accent with equalizer bars, trailing
// actions placed as the design draws them with 48 px targets.
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../controls/harness.dart';
import 'support.dart';

const _len = Duration(minutes: 3, seconds: 42);

Widget _row({
  bool current = false,
  bool playing = true,
  OffbeatRowDensity density = OffbeatRowDensity.simple,
  OffbeatTrackLead lead = OffbeatTrackLead.artwork,
  OffbeatTrackTrailing trailing = OffbeatTrackTrailing.more,
  VoidCallback? onTap,
  VoidCallback? onMore,
}) => Column(
  children: [
    OffbeatTrackRow(
      title: 'Salt in the Wiring',
      subtitle: 'Mira Solanke',
      artwork: const TestImage(Color(0xFF0F4C5C)),
      lead: lead,
      index: 1,
      duration: _len,
      trailing: trailing,
      current: current,
      playing: playing,
      density: density,
      onTap: onTap ?? () {},
      onMore: onMore ?? () {},
    ),
  ],
);

void main() {
  group('formatTrackTime', () {
    test('m:ss below an hour, h:mm:ss above', () {
      expect(formatTrackTime(Duration.zero), '0:00');
      expect(formatTrackTime(const Duration(seconds: 7)), '0:07');
      expect(formatTrackTime(_len), '3:42');
      expect(
        formatTrackTime(const Duration(minutes: 59, seconds: 59)),
        '59:59',
      );
      expect(formatTrackTime(const Duration(hours: 1)), '1:00:00');
      expect(
        formatTrackTime(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03',
      );
      expect(formatTrackTime(const Duration(seconds: -5)), '0:00');
      // Parts of a second are dropped, as a player shows them.
      expect(formatTrackTime(const Duration(milliseconds: 1999)), '0:01');
    });
  });

  group('OffbeatTrackRow', () {
    for (final (density, height, sleeve) in const [
      (OffbeatRowDensity.simple, 60.0, 48.0),
      (OffbeatRowDensity.studio, 52.0, 40.0),
    ]) {
      testWidgets('${density.name}: $height px tall, $sleeve px sleeve, '
          'title in body-l, artist in label', (tester) async {
        await pumpControl(
          tester,
          _row(density: density),
          theme: OffbeatTheme.dark,
        );
        expect(tester.getSize(find.byType(OffbeatTrackRow)), Size(390, height));
        expect(
          tester.getSize(find.byType(OffbeatArtwork)),
          Size.square(sleeve),
        );
        // The sleeve starts at the screen margin; the text 12 after it.
        expect(tester.getTopLeft(find.byType(OffbeatArtwork)).dx, 20);
        expect(
          tester.getTopLeft(find.text('Salt in the Wiring')).dx,
          20 + sleeve + 12,
        );
        final title = tester.widget<Text>(find.text('Salt in the Wiring'));
        expect(title.style!.fontSize, 16);
        expect(title.style!.color, OffbeatColors.dark.text1);
        expect(title.maxLines, 1);
        expect(title.overflow, TextOverflow.ellipsis);
        final sub = tester.widget<Text>(find.text('Mira Solanke'));
        expect(sub.style!.fontSize, 13);
        expect(sub.style!.fontWeight, FontWeight.w400);
        expect(sub.style!.color, OffbeatColors.dark.text2);
      });
    }

    for (final dark in [true, false]) {
      testWidgets('current: title in the accent (${dark ? 'dark' : 'light'}), '
          'read as selected and "Now playing"', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpControl(
          tester,
          _row(current: true),
          theme: accentTheme(dark: dark),
        );
        final title = tester.widget<Text>(find.text('Salt in the Wiring'));
        expect(
          title.style!.color,
          dark ? lowTide.accentDark : lowTide.accentLight,
        );
        final row = tester.getSemantics(hitBoxOf(find.byType(OffbeatTrackRow)));
        expect(row.label, contains('Salt in the Wiring'));
        expect(row.label, contains('Mira Solanke'));
        expect(row.label, contains('Now playing'));
        expect(row.flagsCollection.isSelected, Tristate.isTrue);
        handle.dispose();
      });
    }

    testWidgets('number lead: the number, or the bars in the accent for the '
        'current track; the bars stop when paused', (tester) async {
      await pumpControl(
        tester,
        _row(lead: OffbeatTrackLead.number),
        theme: accentTheme(),
      );
      expect(find.text('1'), findsOneWidget);
      expect(find.byType(OffbeatEqBars), findsNothing);
      expect(tester.getSize(find.text('1')).width, lessThanOrEqualTo(24));

      await pumpControl(
        tester,
        _row(lead: OffbeatTrackLead.number, current: true),
        theme: accentTheme(),
      );
      expect(find.text('1'), findsNothing);
      final bars = tester.widget<OffbeatEqBars>(find.byType(OffbeatEqBars));
      expect(bars.playing, isTrue);
      expect(tester.hasRunningAnimations, isTrue);

      await pumpControl(
        tester,
        _row(lead: OffbeatTrackLead.number, current: true, playing: false),
        theme: accentTheme(),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widget<OffbeatEqBars>(find.byType(OffbeatEqBars)).playing,
        isFalse,
      );
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('more: a 48 × 48 target around a 44 px circle 12 from the '
        'edge, named after the track; it does not tap the row', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0, more = 0;
      await pumpControl(
        tester,
        _row(onTap: () => taps++, onMore: () => more++),
        theme: OffbeatTheme.dark,
      );
      final button = find.byType(OffbeatIconButton);
      final circle = find.descendant(
        of: button,
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.getSize(circle), const Size(44, 44));
      expect(tester.getTopRight(circle).dx, 390 - 12);
      expect(tester.getSize(hitBoxOf(button)), const Size(48, 48));
      expect(
        tester.getSemantics(hitBoxOf(button)),
        isSemantics(
          label: 'More options for Salt in the Wiring',
          isButton: true,
        ),
      );
      await tester.tap(button);
      expect((taps, more), (0, 1));
      await tester.tap(find.text('Salt in the Wiring'));
      expect((taps, more), (1, 1));
      handle.dispose();
    });

    testWidgets('duration, both, drag: placed as the design draws them', (
      tester,
    ) async {
      await pumpControl(
        tester,
        _row(trailing: OffbeatTrackTrailing.duration),
        theme: OffbeatTheme.dark,
      );
      // Text, 4 px padding, 8 px of space, 12 px of row padding.
      expect(tester.getTopRight(find.text('3:42')).dx, 390 - 24);
      final time = tester.widget<Text>(find.text('3:42'));
      expect(time.style!.color, OffbeatColors.dark.text3);
      expect(
        time.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      await pumpControl(
        tester,
        _row(trailing: OffbeatTrackTrailing.both),
        theme: OffbeatTheme.dark,
      );
      // Text, 4 px padding, the 44 px button, 12 px of row padding.
      expect(tester.getTopRight(find.text('3:42')).dx, 390 - 60);
      expect(find.byType(OffbeatIconButton), findsOneWidget);

      await pumpControl(
        tester,
        _row(trailing: OffbeatTrackTrailing.drag),
        theme: OffbeatTheme.dark,
      );
      // The grip's centre: 12 + 22 from the edge.
      expect(
        tester.getCenter(find.byIcon(OffbeatIcons.gripVertical)).dx,
        390 - 34,
      );

      await pumpControl(
        tester,
        _row(trailing: OffbeatTrackTrailing.none),
        theme: OffbeatTheme.dark,
      );
      expect(find.byType(OffbeatIconButton), findsNothing);
      expect(find.text('3:42'), findsNothing);
      // No trailing: the text runs to the screen margin.
      expect(tester.getTopRight(find.byType(Expanded).first).dx, 390 - 20);
    });

    testWidgets('pressed, the row turns surface-3', (tester) async {
      await pumpControl(tester, _row(), theme: OffbeatTheme.dark);
      final row = find.byType(OffbeatListRow);
      expect(fillOf(tester, row), Colors.transparent);
      final g = await tester.startGesture(
        tester.getCenter(find.text('Salt in the Wiring')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(fillOf(tester, row), OffbeatColors.dark.surface3);
      await g.up();
      await tester.pumpAndSettle();
      expect(fillOf(tester, row), Colors.transparent);
    });

    testWidgets('large text: taller row, titles may take two lines', (
      tester,
    ) async {
      await pumpControl(
        tester,
        _row(trailing: OffbeatTrackTrailing.both),
        theme: OffbeatTheme.dark,
        size: const Size(360, 640),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(tester.widget<Text>(find.text('Salt in the Wiring')).maxLines, 2);
      expect(
        tester.getSize(find.byType(OffbeatTrackRow)).height,
        greaterThan(60),
      );
    });
  });

  group('OffbeatListRow', () {
    testWidgets('without onTap it is plain text, not a button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        const Column(
          children: [OffbeatListRow(title: 'Play next', subtitle: 'Queue')],
        ),
        theme: OffbeatTheme.dark,
      );
      expect(find.byType(OffbeatPressable), findsNothing);
      final node = tester.getSemantics(find.byType(OffbeatListRow));
      expect(node.flagsCollection.isButton, isFalse);
      expect(node.label, 'Play next\nQueue');
      handle.dispose();
    });
  });

  group('OffbeatListRow, sub-line highlights (WI-032)', () {
    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('$name: the ranges in text-1 at weight 600, the rest in '
          'text-2 at 400 (no accent, design-direction §2.2)', (tester) async {
        await pumpControl(
          tester,
          const OffbeatListRow(
            title: 'Salt in the Wiring',
            subtitle: 'Low tide radio, play it slow',
            subtitleHighlights: [TextRange(start: 0, end: 8)],
          ),
          theme: theme,
        );
        final t = tokensAt(tester, find.byType(OffbeatListRow));
        final rich = tester.widget<RichText>(
          find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText() == 'Low tide radio, play it slow',
          ),
        );
        final root = rich.text as TextSpan;
        final spans = <(String, TextStyle?)>[];
        root.visitChildren((span) {
          if (span is TextSpan && span.text != null) {
            spans.add((span.text!, span.style));
          }
          return true;
        });
        expect(
          [for (final (text, _) in spans) text],
          ['Low tide', ' radio, play it slow'],
        );
        final highlight = spans.first.$2!;
        expect(highlight.color, t.text1);
        expect(highlight.fontWeight, FontWeight.w600);
        expect(root.style!.color, t.text2);
        expect(root.style!.fontWeight, FontWeight.w400);
      });
    }

    testWidgets('spread words: one span each; ranges past the end ignored', (
      tester,
    ) async {
      await pumpControl(
        tester,
        const OffbeatListRow(
          title: 'Copper Kettle',
          subtitle: 'the tide is low tonight',
          subtitleHighlights: [
            TextRange(start: 4, end: 8),
            TextRange(start: 12, end: 15),
            TextRange(start: 40, end: 44),
          ],
        ),
        theme: themes['dark']!,
      );
      expect(find.text('the tide is low tonight'), findsOneWidget);
      final rich = tester.widget<RichText>(
        find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText() == 'the tide is low tonight',
        ),
      );
      final texts = <String>[];
      rich.text.visitChildren((span) {
        if (span is TextSpan && span.text != null) texts.add(span.text!);
        return true;
      });
      expect(texts, ['the ', 'tide', ' is ', 'low', ' tonight']);
    });
  });

  group('row height override (WI-034)', () {
    testWidgets('a track row with minHeight 48 is 48 tall, its whole row '
        'one 48 px target, the duration and more button inside', (
      tester,
    ) async {
      var taps = 0;
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatTrackRow(
              title: 'Salt in the Wiring',
              lead: OffbeatTrackLead.number,
              index: 1,
              duration: _len,
              trailing: OffbeatTrackTrailing.both,
              density: OffbeatRowDensity.studio,
              minHeight: 48,
              onTap: () => taps++,
              onMore: () {},
            ),
          ],
        ),
        theme: accentTheme(),
      );
      final row = find.byType(OffbeatTrackRow);
      expect(tester.getSize(row).height, 48);
      expect(
        tester.widget<OffbeatListRow>(find.byType(OffbeatListRow)).rowHeight,
        48,
      );
      expect(find.text('3:42'), findsOneWidget);
      expect(tester.getSize(find.byType(OffbeatIconButton)).height, 48);
      await tester.tap(find.text('Salt in the Wiring'));
      expect(taps, 1);
    });

    testWidgets('without it the density\'s height stays', (tester) async {
      await pumpControl(
        tester,
        _row(density: OffbeatRowDensity.studio),
        theme: accentTheme(),
      );
      expect(tester.getSize(find.byType(OffbeatTrackRow)).height, 52);
    });

    test('never under the 48 px target', () {
      expect(
        () => OffbeatListRow(title: 'Too low', minHeight: 46),
        throwsAssertionError,
      );
    });

    testWidgets('grows with large text', (tester) async {
      await pumpControl(
        tester,
        const Column(
          children: [
            OffbeatListRow(
              title: 'Salt in the Wiring',
              subtitle: 'Mira Solanke',
              minHeight: 48,
            ),
          ],
        ),
        theme: accentTheme(),
        textScale: 2,
      );
      expect(
        tester.getSize(find.byType(OffbeatListRow)).height,
        greaterThan(48),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
