// WI-032: Search's browse tile and grid (S-11) and the top-result card
// (S-12): sizes and colours from `s_shared.js`, targets, semantics, both
// themes, 2 sizes × 2 text scales.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';

import '../controls/harness.dart';
import 'support.dart';

const _sleeve = TestImage(Color(0xFF6A8CAF));

void main() {
  group('OffbeatBrowseTile', () {
    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('$name: 48 px sleeve, 8 padding, 12 gap, at least 64 '
          'tall, surface-1 with 14 px corners, body-l 600 in text-1', (
        tester,
      ) async {
        await pumpControl(
          tester,
          Center(
            child: SizedBox(
              width: 170,
              child: OffbeatBrowseTile(
                label: 'Jazz',
                artwork: _sleeve,
                onTap: () {},
              ),
            ),
          ),
          theme: theme,
        );
        final t = tokensAt(tester, find.byType(OffbeatBrowseTile));
        final tile = tester.getRect(find.byType(OffbeatBrowseTile));
        final sleeve = tester.getRect(find.byType(OffbeatArtwork));

        expect(tile.height, 64);
        expect(sleeve.size, const Size.square(48));
        expect(sleeve.left - tile.left, 8);
        final label = tester.getRect(find.text('Jazz'));
        expect(label.left - sleeve.right, 12);
        final style = tester.widget<Text>(find.text('Jazz')).style!;
        expect(style.fontSize, 16);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.color, t.text1);
        expect(fillOf(tester, find.byType(OffbeatBrowseTile)), t.surface1);
      });
    }

    testWidgets('a tap opens; read as a link with its label', (tester) async {
      var taps = 0;
      await pumpControl(
        tester,
        Center(
          child: SizedBox(
            width: 170,
            child: OffbeatBrowseTile(label: 'Jazz', onTap: () => taps++),
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      await tester.tap(find.text('Jazz'));
      expect(taps, 1);
      expect(find.bySemanticsLabel('Jazz'), findsOneWidget);
    });

    for (final size in screenSizes) {
      for (final scale in textScales) {
        testWidgets('grid of six at ${size.width.toInt()} × '
            '${size.height.toInt()}, text × $scale: two columns, rows as '
            'tall as their taller tile, no overflow', (tester) async {
          await pumpControl(
            tester,
            SingleChildScrollView(
              child: OffbeatBrowseTileGrid(
                tiles: [
                  for (final name in const [
                    'Ambient',
                    'Indie',
                    'Jazz',
                    'Folk',
                    'Contemporary Christian music',
                    'Soul',
                  ])
                    OffbeatBrowseTile(label: name, onTap: () {}),
                ],
              ),
            ),
            theme: OffbeatTheme.light,
            size: size,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          final a = tester.getRect(find.byType(OffbeatBrowseTile).at(4));
          final b = tester.getRect(find.byType(OffbeatBrowseTile).at(5));
          expect(a.top, b.top);
          expect(a.height, b.height);
          expect(b.left - a.right, 8);
          expect(a.left, 20);
          expect(size.width - b.right, 20);
        });
      }
    }
  });

  group('OffbeatTopResultCard', () {
    Widget card({
      VoidCallback? onTap,
      VoidCallback? onPlay,
      bool withPlay = true,
      bool round = false,
    }) => Align(
      alignment: Alignment.topCenter,
      child: OffbeatTopResultCard(
        title: 'Low Tide Radio',
        subtitle: 'Album by Mira Solanke',
        artwork: _sleeve,
        round: round,
        playLabel: 'Play Low Tide Radio',
        onTap: onTap ?? () {},
        onPlay: withPlay ? (onPlay ?? () {}) : null,
      ),
    );

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('$name: 72 px sleeve, 12 padding, 14 gap, display-m '
          'title, label subtitle in text-2, 48 px play in the primary fill', (
        tester,
      ) async {
        await pumpControl(tester, card(), theme: theme);
        final t = tokensAt(tester, find.byType(OffbeatTopResultCard));
        final colors = ControlColors.of(
          tester.element(find.byType(OffbeatTopResultCard)),
        );
        final sleeve = tester.getRect(find.byType(OffbeatArtwork));
        final title = tester.widget<Text>(find.text('Low Tide Radio'));
        final subtitle = tester.widget<Text>(
          find.text('Album by Mira Solanke'),
        );

        expect(sleeve.size, const Size.square(72));
        expect(sleeve.left, 20 + 12);
        expect(
          tester.getRect(find.text('Low Tide Radio')).left,
          sleeve.right + 14,
        );
        expect(title.style!.fontSize, 26);
        expect(title.style!.color, t.text1);
        expect(subtitle.style!.fontSize, 13);
        expect(subtitle.style!.fontWeight, FontWeight.w400);
        expect(subtitle.style!.color, t.text2);

        final play = find.bySemanticsLabel('Play Low Tide Radio');
        expect(play, findsOneWidget);
        expect(tester.getSize(play), const Size.square(48));
        final circle = tester.widget<Container>(
          find.descendant(
            of: find.byType(OffbeatTopResultCard),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is ShapeDecoration &&
                  (w.decoration! as ShapeDecoration).shape is CircleBorder,
            ),
          ),
        );
        expect(
          (circle.decoration! as ShapeDecoration).color,
          colors.primaryFill,
        );
        expect(
          tester.getRect(play).right,
          390 - 20 - 12,
          reason: 'the button ends at the card padding',
        );
      });
    }

    testWidgets('the card opens, the button plays; no button without onPlay', (
      tester,
    ) async {
      var opened = 0;
      var played = 0;
      await pumpControl(
        tester,
        card(onTap: () => opened++, onPlay: () => played++),
        theme: OffbeatTheme.dark,
      );
      await tester.tap(find.text('Low Tide Radio'));
      await tester.tap(find.bySemanticsLabel('Play Low Tide Radio'));
      expect((opened, played), (1, 1));

      await pumpControl(
        tester,
        card(withPlay: false),
        theme: OffbeatTheme.dark,
      );
      expect(find.bySemanticsLabel('Play Low Tide Radio'), findsNothing);
    });

    testWidgets('round for an artist', (tester) async {
      await pumpControl(tester, card(round: true), theme: OffbeatTheme.dark);
      expect(
        tester.widget<OffbeatArtwork>(find.byType(OffbeatArtwork)).shape,
        OffbeatArtworkShape.circle,
      );
    });

    for (final size in screenSizes) {
      for (final scale in textScales) {
        testWidgets('${size.width.toInt()} × ${size.height.toInt()}, text × '
            '$scale: no overflow', (tester) async {
          await pumpControl(
            tester,
            card(),
            theme: OffbeatTheme.light,
            size: size,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
