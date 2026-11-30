// WI-018: tile, card and shelf (`kit.js` `K.tile`, `K.card`, `K.shelf`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../controls/harness.dart';
import 'support.dart';

void main() {
  group('OffbeatTile', () {
    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('surface-1, card corners, 6 padding, 44 px sleeve, label '
          'type ($name); pressed surface-3', (tester) async {
        var taps = 0;
        await pumpControl(
          tester,
          Center(
            child: SizedBox(
              width: 171,
              child: OffbeatTile(
                label: 'Low Tide Radio',
                artwork: const TestImage(Color(0xFF0F4C5C)),
                onTap: () => taps++,
              ),
            ),
          ),
          theme: theme,
        );
        final c = theme.extension<OffbeatColors>()!;
        final tile = find.byType(OffbeatTile);
        expect(tester.getSize(tile), const Size(171, 56));
        final box =
            tester
                    .widget<AnimatedContainer>(
                      find.descendant(
                        of: tile,
                        matching: find.byType(AnimatedContainer),
                      ),
                    )
                    .decoration!
                as ShapeDecoration;
        expect(box.color, c.surface1);
        expect(
          (box.shape as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(14),
        );
        expect(
          tester.getTopLeft(find.byType(OffbeatArtwork)) -
              tester.getTopLeft(tile),
          const Offset(6, 6),
        );
        expect(tester.getSize(find.byType(OffbeatArtwork)), const Size(44, 44));
        final label = tester.widget<Text>(find.text('Low Tide Radio'));
        expect(label.style!.fontSize, 13);
        expect(label.style!.color, c.text1);
        expect(label.maxLines, 2);
        expect(
          tester.getTopLeft(find.text('Low Tide Radio')).dx -
              tester.getTopLeft(tile).dx,
          6 + 44 + 10,
        );

        final g = await tester.startGesture(tester.getCenter(tile));
        await tester.pump(const Duration(milliseconds: 200));
        expect(fillOf(tester, tile), c.surface3);
        await g.up();
        expect(taps, 1);
      });
    }

    testWidgets('a link named by its label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        Center(
          child: SizedBox(
            width: 171,
            child: OffbeatTile(label: 'Liked songs', onTap: () {}),
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(
        tester.getSemantics(hitBoxOf(find.byType(OffbeatTile))),
        isSemantics(label: 'Liked songs', isLink: true),
      );
      handle.dispose();
    });
  });

  group('OffbeatCard', () {
    testWidgets('148 px sleeve with 10 px corners, title in body 600, '
        'sub-line in label 400 text-2, 8 under the sleeve', (tester) async {
      var taps = 0;
      await pumpControl(
        tester,
        Center(
          child: OffbeatCard(
            title: 'Monday, gently',
            subtitle: 'Soft, slow starts',
            artwork: const TestImage(Color(0xFFF3B6B6)),
            onTap: () => taps++,
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      const c = OffbeatColors.dark;
      final card = find.byType(OffbeatCard);
      expect(tester.getSize(card).width, 148);
      final art = find.byType(OffbeatArtwork);
      expect(tester.getSize(art), const Size(148, 148));
      expect(
        tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
        BorderRadius.circular(10),
      );
      expect(
        tester.getTopLeft(find.text('Monday, gently')).dy -
            tester.getBottomLeft(art).dy,
        8,
      );
      final title = tester.widget<Text>(find.text('Monday, gently'));
      expect(title.style!.fontSize, 14);
      expect(title.style!.fontWeight, FontWeight.w600);
      expect(title.style!.color, c.text1);
      expect(title.maxLines, 1);
      final sub = tester.widget<Text>(find.text('Soft, slow starts'));
      expect(sub.style!.fontSize, 13);
      expect(sub.style!.fontWeight, FontWeight.w400);
      expect(sub.style!.color, c.text2);
      await tester.tap(card);
      expect(taps, 1);
    });

    testWidgets('round: a circle with the name centred under it', (
      tester,
    ) async {
      await pumpControl(
        tester,
        Center(
          child: OffbeatCard(
            title: 'Asha & The Offbeats',
            size: 112,
            round: true,
            onTap: () {},
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(
        tester.widget<OffbeatArtwork>(find.byType(OffbeatArtwork)).shape,
        OffbeatArtworkShape.circle,
      );
      final name = tester.widget<Text>(find.text('Asha & The Offbeats'));
      expect(name.textAlign, TextAlign.center);
      expect(name.maxLines, 2);
      expect(
        tester.getCenter(find.text('Asha & The Offbeats')).dx,
        closeTo(tester.getCenter(find.byType(OffbeatArtwork)).dx, 0.5),
      );
    });

    testWidgets('pressed, the artwork takes the 12 % overlay; a link named '
        'by its text', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        Center(
          child: OffbeatCard(
            title: 'Late shift',
            subtitle: 'After midnight',
            onTap: () {},
          ),
        ),
        theme: OffbeatTheme.dark,
      );
      double overlay() => tester
          .widget<AnimatedOpacity>(
            find.descendant(
              of: find.byType(OffbeatCard),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      expect(overlay(), 0);
      final g = await tester.startGesture(
        tester.getCenter(find.byType(OffbeatArtwork)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(overlay(), 1);
      await g.up();
      final node = tester.getSemantics(hitBoxOf(find.byType(OffbeatCard)));
      expect(node.label, 'Late shift\nAfter midnight');
      expect(node.flagsCollection.isLink, isTrue);
      handle.dispose();
    });
  });

  group('OffbeatShelf', () {
    testWidgets('header with a link, cards 14 apart from the screen margin, '
        'scrolls sideways', (tester) async {
      var links = 0;
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatShelf(
              title: 'New for you',
              linkLabel: 'See all',
              onLink: () => links++,
              children: [
                for (final t in [
                  'Velvet Static',
                  'Small Hours',
                  'Tin Roof Rain',
                ])
                  OffbeatCard(title: t, size: 132, onTap: () {}),
              ],
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      expect(find.text('New for you'), findsOneWidget);
      await tester.tap(find.text('See all'));
      expect(links, 1);
      final cards = find.byType(OffbeatCard);
      expect(tester.getTopLeft(cards.at(0)).dx, 20);
      expect(tester.getTopLeft(cards.at(1)).dx, 20 + 132 + 14);
      expect(tester.getTopLeft(cards.at(2)).dx, 20 + 2 * (132 + 14));
      // The third card runs off the 390 px screen; dragging brings it in.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopRight(cards.at(2)).dx, lessThanOrEqualTo(390));
    });

    testWidgets('without a title there is no header', (tester) async {
      await pumpControl(
        tester,
        Column(
          children: [
            OffbeatShelf(
              children: [OffbeatCard(title: 'Small Hours', onTap: () {})],
            ),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      expect(find.byType(OffbeatSectionHeader), findsNothing);
    });
  });
}
